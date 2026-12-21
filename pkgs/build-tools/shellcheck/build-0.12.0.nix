{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  manualArchive,
  packagePlan,
  devMode ? false,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  plan = builtins.fromJSON (builtins.readFile packagePlan);
  root = plan.shellcheck;
  modeFlags = root.flags // {
    dev-mode = final.devMode;
  };
  compiler = "${final.ghc}/bin/ghc";
  packageManager = "${final.ghc}/bin/ghc-pkg";
  renderFlags =
    flags:
    lib.concatStringsSep " " (
      lib.mapAttrsToList (name: value: if value then name else "-${name}") flags
    );
  renderDependencies =
    dependencies:
    lib.escapeShellArgs (lib.mapAttrsToList (name: version: "${name}-${version}") dependencies);
  hackage = entry: "https://hackage-content.haskell.org/package/${entry.package}-${entry.version}";
  stageCabalFile =
    entry:
    let
      cabalFile = import <nix/fetchurl.nix> {
        name = "${entry.package}-${entry.version}-r${toString entry.revision}.cabal";
        url = "${hackage entry}/revision/${toString entry.revision}.cabal";
        sha256 = entry.cabal_sha256;
      };
    in
    if entry.revision == 0 then
      ''printf '%s  %s\n' '${entry.cabal_sha256}' '${entry.package}.cabal' | sha256sum --check --strict''
    else
      "cp ${cabalFile} '${entry.package}.cabal' ";
  buildDependency =
    entry:
    let
      release = "${entry.package}-${entry.version}";
      source = import <nix/fetchurl.nix> {
        url = "${hackage entry}/${release}.tar.gz";
        sha256 = entry.src_sha256;
      };
    in
    ''
      mkdir -p "$work/${release}"
      tar --extract --gzip --strip-components=1 --directory="$work/${release}" --file=${source}
      (
        cd "$work/${release}"
        ${stageCabalFile entry}
        configurePackage ${lib.escapeShellArg (renderFlags entry.flags)} ${renderDependencies entry.dependencies} -- 'lib:${entry.package}'
        buildPackage
      )
    '';
in
assert root.package == "ShellCheck" && root.version == version;
assert plan.compiler == "ghc-${ghc.version}";
assert builtins.all (
  entry: entry.libraries == [ entry.package ] && entry.executables == [ ] && entry.buildTools == { }
) plan.dependencies;
{
  pname = "shellcheck";
  inherit
    base
    src
    version
    ghc
    manualArchive
    packagePlan
    devMode
    ;
  inherit (tools) bash coreutils;

  buildFeatures = {
    inherit (final) devMode;
    inherit (plan) indexState;
  };
  installedInterface = {
    inherit (final) devMode;
    sourceBuilt = true;
    editorConfig = true;
    manualPage = "share/man/man1/shellcheck.1";
    packageDatabase = "lib/package.conf.d";
  };
  environment.tools = [
    final.ghc
    tools.binutils
    tools.coreutils
    tools.gcc
    tools.grep
    tools.gnutar
    tools.gzip
    tools.xz
  ];
  runtime.libraries = [ final.ghc ];

  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "shellcheck.build-offline" ''
      export GHC_ENVIRONMENT=-
      unset GHC_PACKAGE_PATH GHCRTS LD_LIBRARY_PATH
      export LOCPATH=${final.ghc.specification.localeData}/lib/locale LC_ALL=C.UTF-8
      export CC=${tools.gcc}/bin/gcc AR=${tools.binutils}/bin/ar LD=${tools.binutils}/bin/ld
      test "$(${compiler} --numeric-version)" = '${final.ghc.version}'
      work="$TVP_SOURCE_ROOT/.shellcheck-cabal"
      db="$out/${final.installedInterface.packageDatabase}"
      mkdir -p "$work" "$out/lib"
      ${packageManager} init "$db"

      packageId() {
        local unit
        unit=$(${packageManager} --global --no-user-package-db --package-db="$db" field "$1" id --simple-output)
        if [[ -z "$unit" || "$unit" == *[[:space:]]* ]]; then
          printf 'Expected one installed Cabal unit for %s, got %s\n' "$1" "$unit" >&2
          return 1
        fi
        printf '%s\n' "$unit"
      }
      for package in ${renderDependencies plan.builtin}; do
        packageId "$package" >/dev/null
      done

      setup="$work/setup"
      printf '%s\n' 'import Distribution.Simple (defaultMain)' 'main = defaultMain' > "$work/Setup.hs"
      ${compiler} -no-user-package-db -package Cabal -outputdir "$work" "$work/Setup.hs" -o "$setup"

      configurePackage() {
        local flags=$1 dependency unit
        shift
        local -a arguments=()
        if [[ -n "$flags" ]]; then
          arguments+=("--flags=$flags")
        fi
        while [[ "$1" != -- ]]; do
          dependency=$1
          unit=$(packageId "$dependency")
          arguments+=("--dependency=''${dependency%-*}=$unit")
          shift
        done
        shift
        # Cabal computes shared-library RPATHs relative to libdir. Keep both
        # library ways in the same per-unit directory so those paths work
        # during later dependency builds as well as after installation.
        "$setup" configure \
          --with-compiler=${compiler} --with-hc-pkg=${packageManager} \
          --package-db=clear --package-db=global --package-db="$db" \
          --exact-configuration --disable-tests --disable-benchmarks \
          --enable-relocatable --enable-library-vanilla --enable-shared \
          --prefix="$out" --libdir='$prefix/lib/haskell/$libname' --libsubdir= --dynlibdir='$libdir' \
          "''${arguments[@]}" "$@"
      }
      buildPackage() {
        "$setup" build -j"$NIX_BUILD_CORES"
        "$setup" copy
        "$setup" register
      }

      ${lib.concatMapStrings buildDependency plan.dependencies}
      ${stageCabalFile root}
      # Template Haskell records the compile-time library paths in the
      # self-recompilation data of .hi files. Installed interfaces are consumed
      # by other packages and no longer need to rebuild their original source.
      configurePackage ${lib.escapeShellArg (renderFlags modeFlags)} ${renderDependencies root.dependencies} -- \
        --ghc-option=-fno-write-if-self-recomp
      buildPackage
      test -x "$out/bin/shellcheck"
      ${
        if final.devMode then
          ''test -x "$out/bin/shellcheck-dev"''
        else
          ''test ! -e "$out/bin/shellcheck-dev"''
      }
    '')
    (command "shellcheck.install-documentation" ''
      install -Dm644 README.md "$out/share/doc/shellcheck/README.md"
      install -Dm644 CHANGELOG.md "$out/share/doc/shellcheck/CHANGELOG.md"
      install -Dm644 LICENSE "$out/share/licenses/shellcheck/LICENSE"
      install -d "$out/share/man/man1"
      tar --extract --xz --to-stdout --file=${final.manualArchive} \
        'shellcheck-v${final.version}/shellcheck.1' > "$out/${final.installedInterface.manualPage}"
      test -s "$out/${final.installedInterface.manualPage}"
    '')
    (steps.split "shellcheck.finalize")
    (outputs.copyArtifacts { })
    {
      name = "shellcheck.finalize-library";
      tools = [
        final.ghc
        tools.coreutils
        tools.patchelf
      ];
      run = ''
        shopt -s nullglob
        for file in "$out"/bin/* "$out"/lib/haskell/*/*.so; do
          rpath=$(${tools.patchelf}/bin/patchelf --print-rpath "$file")
          IFS=: read -r -a paths <<< "$rpath"
          finalPaths=()
          for path in "''${paths[@]}"; do
            case "$path" in
              '$ORIGIN') path=$(dirname "$file") ;;
              '$ORIGIN/'*) path=$(realpath -m "$(dirname "$file")/''${path#\$ORIGIN/}") ;;
              "$TVP_ARTIFACT_ROOT"|"$TVP_ARTIFACT_ROOT/"*) path="$out''${path#"$TVP_ARTIFACT_ROOT"}" ;;
            esac
            finalPaths+=("$path")
          done
          pathList=$(IFS=:; printf '%s' "''${finalPaths[*]}")
          ${tools.patchelf}/bin/patchelf --set-rpath "$pathList" "$file"
          ${tools.patchelf}/bin/patchelf --shrink-rpath "$file"
        done
        db="$out/${final.installedInterface.packageDatabase}"
        ${packageManager} --global --no-user-package-db --package-db="$db" recache
        ${packageManager} --global --no-user-package-db --package-db="$db" check
      '';
    }
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
      ];
      elfKinds = [ "runtime" ];
    })
  ];
  meta = {
    description = "Source-built shell script analyzer and Haskell analysis library";
    homepage = "https://www.shellcheck.net/";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.fromSource ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "shellcheck";
  };
}
