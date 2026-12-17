{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  gmp,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  compilerVersion = final.ghc.version;
  compilerTop = "${final.ghc}/${final.ghc.specification.sourceLayout.topDirectory}";
  packageId = "mtl-${final.version}";
in
{
  pname = "mtl";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    gmp
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    packageDatabase = "lib/ghc-${compilerVersion}/package.conf.d";
    libraryDirectory = "lib/ghc-${compilerVersion}/${packageId}";
    documentationDirectory = "share/doc/mtl";
    htmlDirectory = "share/doc/mtl/html";
    sourceDirectory = "share/doc/mtl/source";
    sourceManifest = "share/doc/mtl/source-inputs.sha256";
  };
  buildFeatures = {
    profile = "native-ghc80-cabal-library";
    inherit compilerVersion;
    baseVersion = "4.9.1.0";
    transformersVersion = "0.5.2.0";
    integerLibrary = final.ghc.specification.buildFeatures.integerLibrary;
    exposedModuleCount = 22;
    safeHaskell = true;
    legacyErrorAndList = true;
    readerStateWriterRWS = true;
    strictAndLazy = true;
    continuationsAndExcept = true;
    libraryWays = [
      "v"
      "p"
      "dyn"
      "p_dyn"
    ];
    ghciLibrary = true;
    haddockHTML = true;
    hoogleDatabase = true;
    hyperlinkedSource = true;
  };
  installedInterface = {
    haskellPackage = "mtl";
    inherit packageId;
    packageDatabaseFlag = "-package-db";
    constructionCompiler = "${final.ghc}";
  };
  environment = {
    tools = [
      final.ghc
      tools.grep
      tools.sed
      tools.findutils
    ];
    libraries = [ final.gmp ];
  };
  runtime.libraries = [
    final.ghc
    final.gmp
  ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "mtl.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      mkdir -p "$HOME" "$TMPDIR"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      test -f Setup.hs
      test -f mtl.cabal
      find Control -type f -name '*.hs' | sort > modules.list
      test "$(wc -l < modules.list)" = 22
      test -z "$(find . -type f \( -name '*.o' -o -name '*.hi' -o -name '*.a' -o -name '*.so' \) -print)"
      sha256sum Setup.hs mtl.cabal LICENSE README.markdown CHANGELOG.markdown > source-inputs.sha256
      while IFS= read -r source; do sha256sum "$source"; done < modules.list >> source-inputs.sha256
      # Use the release's real Setup and the compiler's actual Cabal/base ABI.
      ${final.ghc}/bin/ghc --make -no-user-package-db -package Cabal Setup.hs -o Setup
    '')
    (command "mtl.configure-build" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      ./Setup configure --global \
        --with-compiler=${final.ghc}/bin/ghc --with-hc-pkg=${final.ghc}/bin/ghc-pkg \
        --with-haddock=${final.ghc}/bin/haddock \
        --prefix="$out" --libdir="$out/lib/ghc-${compilerVersion}" \
        --libsubdir='${packageId}' --ipid='${packageId}' \
        --dynlibdir="$out/${final.sourceLayout.libraryDirectory}" \
        --docdir="$out/${final.sourceLayout.documentationDirectory}" \
        --htmldir="$out/${final.sourceLayout.htmlDirectory}" \
        --haddockdir="$out/${final.sourceLayout.htmlDirectory}" \
        --enable-library-vanilla --enable-library-profiling --enable-shared --enable-library-for-ghci \
        --library-profiling-detail=exported-functions
      ./Setup build -j"$NIX_BUILD_CORES"
      ./Setup haddock --html --hoogle --haddock-option=--hyperlinked-source
    '')
    (command "mtl.profiled-shared-library" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      # Cabal1.24 builds v/p/dyn separately. Supply the fourth supported GHC8
      # way explicitly using the same authored modules, package identity,
      # dependency IDs, Safe language contract and generated version macros.
      # No source module is replaced or compiled from an archived product.
      mkdir -p dist/p_dyn
      mapfile -t sources < modules.list
      ${final.ghc}/bin/ghc --make -no-link -j"$NIX_BUILD_CORES" \
        -no-user-package-db -hide-all-packages \
        -package-id base-4.9.1.0 -package-id transformers-0.5.2.0 \
        -this-unit-id '${packageId}' -XHaskell2010 -XSafe -O \
        -prof -dynamic -fPIC -fprof-auto-exported -hisuf p_dyn_hi -osuf p_dyn_o \
        -i. -idist/build/autogen -optP-include -optPdist/build/autogen/cabal_macros.h \
        -odir dist/p_dyn -hidir dist/p_dyn "''${sources[@]}"
      mapfile -d "" -t objects < <(find dist/p_dyn -type f -name '*.p_dyn_o' -print0 | sort -z)
      test "''${#objects[@]}" = 22
      ${final.ghc}/bin/ghc -shared -prof -dynamic -fPIC \
        -no-user-package-db -hide-all-packages -no-auto-link-packages \
        -package-id base-4.9.1.0 -package-id transformers-0.5.2.0 \
        -this-unit-id '${packageId}' \
        -o 'dist/libHS${packageId}_p-ghc${compilerVersion}.so' "''${objects[@]}"
    '')
    (command "mtl.install-artifact" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      ./Setup copy
      mkdir -p "$out/${final.sourceLayout.packageDatabase}"
      ./Setup register --gen-pkg-config="$out/${final.sourceLayout.packageDatabase}/${packageId}.conf"
      directory="$out/${final.sourceLayout.libraryDirectory}"
      install -m755 'dist/libHS${packageId}_p-ghc${compilerVersion}.so' "$directory/"
      while IFS= read -r source; do
        stem="''${source%.hs}"
        install -Dm644 "dist/p_dyn/$stem.p_dyn_hi" "$directory/$stem.p_dyn_hi"
      done < modules.list
      install -d "$out/${final.sourceLayout.sourceDirectory}" "$out/share/licenses/mtl"
      cp -r Control "$out/${final.sourceLayout.sourceDirectory}/"
      cp Setup.hs mtl.cabal "$out/${final.sourceLayout.sourceDirectory}/"
      cp README.markdown CHANGELOG.markdown modules.list source-inputs.sha256 "$out/${final.sourceLayout.documentationDirectory}/"
      cp ${./README.md} "$out/${final.sourceLayout.documentationDirectory}/TVP.md"
      cp LICENSE "$out/share/licenses/mtl/"
      printf '%s\n' '${final.ghc}' > "$out/${final.sourceLayout.documentationDirectory}/compiler"
      test -s "$out/${final.sourceLayout.htmlDirectory}/mtl.haddock"
      test -s "$out/${final.sourceLayout.htmlDirectory}/mtl.txt"
      test -s "$out/${final.sourceLayout.htmlDirectory}/src/Control.Monad.Except.html"
    '')
    (steps.split "mtl.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText { paths = [ final.sourceLayout.packageDatabase ]; })
    (outputs.rpaths {
      paths = [ "lib" ];
      libraries = final.runtime.libraries;
      elfKinds = [ "runtime" ];
    })
    (steps.command
      {
        cwd = ".";
        environment.tools = [
          final.ghc
          tools.coreutils
          tools.findutils
          tools.grep
          tools.patchelf
        ];
      }
      "mtl.runtime-registration"
      ''
        export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home"
        mkdir -p "$HOME"
        unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
        find '${compilerTop}' -type f -name 'libHS*.so' -printf '%h\n' | sort -u > provider-directories.txt
        test -s provider-directories.txt
        providerPaths=$(paste -sd: provider-directories.txt)
        find "$out/${final.sourceLayout.libraryDirectory}" -type f -name '*.so' -print0 | while IFS= read -r -d "" file; do
          rpath=$(${tools.patchelf}/bin/patchelf --print-rpath "$file")
          ${tools.patchelf}/bin/patchelf --set-rpath "$providerPaths''${rpath:+:$rpath}" "$file"
        done
        db="$out/${final.sourceLayout.packageDatabase}"
        ${final.ghc}/bin/ghc-pkg --no-user-package-db --package-db="$db" recache
        ${final.ghc}/bin/ghc-pkg --no-user-package-db --package-db="$db" check
        if grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$db"; then
          printf '%s\n' 'mtl registration retains the internal artifact prefix.' >&2
          exit 1
        fi
      ''
    )
    (outputs.checkPaths {
      paths = [ "lib" ];
      elfKinds = [ "runtime" ];
    })
  ];
  meta = {
    description = "Complete native mtl monad classes, transformers and four library ways for GHC8.0";
    homepage = "https://hackage.haskell.org/package/mtl";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
