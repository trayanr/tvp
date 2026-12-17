{ package, context, ... }:
let
  spec = package.specification;
  ghc = package.tvp.declaredDependencies.ghc;
  tools = spec.base.tools;
  db = "${package}/${spec.sourceLayout.packageDatabase}";
  library = "${package}/${spec.sourceLayout.libraryDirectory}";
  html = "${package}/${spec.sourceLayout.htmlDirectory}";
  common = ''
    export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home"
    mkdir -p "$HOME"
    unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
    bounded() { ${tools.coreutils}/bin/timeout --kill-after=5s 120s "$@"; }
  '';
  consumer = fixture: marker: {
    tools = [
      ghc
      tools.grep
      tools.binutils
    ];
    script = common + ''
      for mode in vanilla profiling dynamic profiling-dynamic; do
        mkdir "$mode"
        (
          cd "$mode"
          cp ${fixture} Main.hs
          flags=()
          rts=()
          case "$mode" in
            profiling) flags=(-prof -auto-all -rtsopts); rts=(-p) ;;
            dynamic) flags=(-dynamic) ;;
            profiling-dynamic) flags=(-prof -dynamic -auto-all -rtsopts); rts=(-p) ;;
          esac
          bounded ${ghc}/bin/ghc +RTS -K50M -RTS --make -v0 -XSafe \
            -no-user-package-db -package-db '${db}' -hide-all-packages \
            -package base -package mtl "''${flags[@]}" Main.hs -o consumer >&2
          bounded ./consumer +RTS "''${rts[@]}" -RTS > stdout
          ${tools.grep}/bin/grep -Fx '${marker}' stdout >&2
          case "$mode" in
            profiling|profiling-dynamic)
              test -s consumer.prof
              ${tools.grep}/bin/grep -F 'COST CENTRE' consumer.prof >&2
              ;;
          esac
          case "$mode" in
            dynamic)
              ${tools.binutils}/bin/readelf -d consumer > needed.txt
              ${tools.grep}/bin/grep -F 'libHSmtl-${package.version}-ghc${ghc.version}.so' needed.txt >&2
              ;;
            profiling-dynamic)
              ${tools.binutils}/bin/readelf -d consumer > needed.txt
              ${tools.grep}/bin/grep -F 'libHSmtl-${package.version}_p-ghc${ghc.version}.so' needed.txt >&2
              ;;
          esac
        )
      done
      printf '%s\n' '${marker}'
    '';
    expected = marker;
  };
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [
        ghc
        tools.grep
        tools.diffutils
        tools.binutils
      ];
      script = common + ''
        pkg() { bounded ${ghc}/bin/ghc-pkg --no-user-package-db --package-db='${db}' "$@"; }
        field() { pkg --simple-output field mtl "$1"; }
        pkg check >&2
        test "$(field version)" = '${package.version}'
        test "$(field id)" = 'mtl-${package.version}'
        test "$(field exposed)" = True
        test "$(field import-dirs)" = '${library}'
        test "$(field library-dirs)" = '${library}'
        test "$(field hs-libraries)" = 'HSmtl-${package.version}'
        test "$(field haddock-interfaces)" = '${html}/mtl.haddock'
        test "$(field haddock-html)" = '${html}'
        modules=$(field exposed-modules)
        test "$(printf '%s\n' "$modules" | wc -w)" = 22
        printf '%s\n' $modules | sort > exposed-modules.txt
        ${tools.diffutils}/bin/cmp ${./modules.txt} exposed-modules.txt
        baseId=$(bounded ${ghc}/bin/ghc-pkg --no-user-package-db --global --simple-output field base id)
        transformersId=$(bounded ${ghc}/bin/ghc-pkg --no-user-package-db --global --simple-output field transformers id)
        test "$baseId" = base-4.9.1.0
        test "$transformersId" = transformers-0.5.2.0
        printf '%s\n' "$baseId" "$transformersId" | sort > expected-dependencies.txt
        dependencies=$(field depends)
        printf '%s\n' $dependencies | sort > dependencies.txt
        ${tools.diffutils}/bin/cmp expected-dependencies.txt dependencies.txt
        test -s '${library}/libHSmtl-${package.version}.a'
        test -s '${library}/libHSmtl-${package.version}_p.a'
        test -s '${library}/HSmtl-${package.version}.o'
        ${tools.binutils}/bin/readelf -h '${library}/HSmtl-${package.version}.o' > ghci-header.txt
        ${tools.grep}/bin/grep -E 'Type:[[:space:]]+REL' ghci-header.txt >&2
        for suffix in '-ghc${ghc.version}.so' '_p-ghc${ghc.version}.so'; do
          ${tools.binutils}/bin/readelf -h '${library}/libHSmtl-${package.version}'"$suffix" > elf-header.txt
          ${tools.grep}/bin/grep -E 'Type:[[:space:]]+DYN' elf-header.txt >&2
        done
        for module in $modules; do
          stem=$(printf '%s' "$module" | tr . /)
          document=$(printf '%s' "$module" | tr . -)
          for suffix in hi p_hi dyn_hi p_dyn_hi; do
            test -s '${library}/'"$stem.$suffix"
            bounded ${ghc}/bin/ghc --show-iface '${library}/'"$stem.$suffix" > module.iface
            ${tools.grep}/bin/grep -Fx 'trusted: safe' module.iface >&2
          done
          test -s '${html}/'"$document.html"
          test -s '${html}/src/'"$module.html"
        done
        test -s '${html}/mtl.haddock'
        test -s '${html}/mtl.txt'
        ${tools.grep}/bin/grep -F 'MonadRWS' '${html}/mtl.txt' >&2
        ${tools.grep}/bin/grep -F 'liftEither' '${html}/mtl.txt' >&2
        ${tools.grep}/bin/grep -F 'src/Control.Monad.Except.html' '${html}/Control-Monad-Except.html' >&2
        ${tools.grep}/bin/grep -F 'modify' '${html}/src/Control.Monad.State.Class.html' >&2
        # Read the installed interface with the matching Haddock ABI rather
        # than treating an interface filename as proof of usable documentation.
        bounded ${ghc}/bin/haddock --gen-index --gen-contents -o documentation \
          --read-interface='${html},${html}/mtl.haddock' >&2
        test -s documentation/index.html
        ${tools.grep}/bin/grep -F '${html}/Control-Monad-Except.html' documentation/index.html >&2
        printf '%s\n' mtl-interfaces-ok
      '';
      expected = "mtl-interfaces-ok";
    };
    classes = consumer ./Classes.hs "mtl-classes-ok";
    effects = consumer ./Effects.hs "mtl-effects-ok";
  };
}
