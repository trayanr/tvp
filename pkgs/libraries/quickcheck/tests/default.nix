{ package, context, ... }:
let
  spec = package.specification;
  ghc = package.tvp.declaredDependencies.ghc;
  tools = spec.base.tools;
  db = "${package}/${spec.sourceLayout.packageDatabase}";
  common = ''
    export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home"
    mkdir -p "$HOME"
    unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
    bounded() { ${tools.coreutils}/bin/timeout --kill-after=5s 120s "$@"; }
  '';
  consumer = fixture: modes: marker: {
    tools = [
      ghc
      tools.grep
    ];
    script = common + ''
      cp ${fixture} Main.hs
      for mode in ${modes}; do
        mkdir "$mode"
        case "$mode" in vanilla) flags= ;; profiling) flags=-prof ;; shared) flags=-dynamic ;; esac
        bounded ${ghc}/bin/ghc +RTS -K50M -RTS --make -v0 -no-user-package-conf \
          -package-conf '${db}' -package QuickCheck $flags -odir "$mode" -hidir "$mode" Main.hs -o "$mode/consumer" >&2
        bounded "./$mode/consumer" > "$mode/stdout"
        ${tools.grep}/bin/grep -Fx '${marker}' "$mode/stdout" >&2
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
        tools.sed
        tools.findutils
      ];
      script = common + ''
        pkg() { ${ghc}/bin/ghc-pkg --no-user-package-conf --package-conf='${db}' "$@"; }
        # GHC7.4's field command retains its label; --simple-output only
        # applies to other commands in this source era.
        field() { pkg field QuickCheck "$1" | ${tools.sed}/bin/sed "1s/^$1: *//"; }
        pkg check >&2
        test "$(field version)" = '${package.version}'
        modules=$(field exposed-modules)
        test "$(printf '%s\n' "$modules" | wc -w)" = 12
        directory=$(field library-dirs)
        library=$(field hs-libraries)
        test "$directory" = '${package}/${spec.sourceLayout.libraryDirectory}'
        test -s "$directory/lib$library.a"
        test -s "$directory/lib''${library}_p.a"
        test -s "$directory/lib$library-ghc${ghc.version}.so"
        test -s "$directory/$library.o"
        for module in $modules; do
          stem=$(printf '%s' "$module" | tr . /)
          test -s "$directory/$stem.hi"
          test -s "$directory/$stem.p_hi"
          test -s "$directory/$stem.dyn_hi"
        done
        test -s '${package}/${spec.sourceLayout.htmlDirectory}/QuickCheck.haddock'
        test -s '${package}/${spec.sourceLayout.htmlDirectory}/QuickCheck.txt'
        test -s '${package}/${spec.sourceLayout.htmlDirectory}/Test-QuickCheck-All.html'
        ${tools.grep}/bin/grep -F 'quickCheckAll' '${package}/${spec.sourceLayout.htmlDirectory}/Test-QuickCheck-All.html' >&2
        # Consume the installed binary interface through Haddock itself.
        bounded ${ghc}/bin/haddock --gen-index --gen-contents -o documentation \
          --read-interface='${package}/${spec.sourceLayout.htmlDirectory},${package}/${spec.sourceLayout.htmlDirectory}/QuickCheck.haddock' >&2
        test -s documentation/index.html
        ${tools.grep}/bin/grep -F '${package}/${spec.sourceLayout.htmlDirectory}/Test-QuickCheck-All.html' documentation/index.html >&2
        printf '%s\n' quickcheck-interfaces-ok
      '';
      expected = "quickcheck-interfaces-ok";
    };
    properties = consumer ./Properties.hs "vanilla profiling shared" "quickcheck-properties-ok";
    template-haskell = consumer ./TemplateHaskell.hs "vanilla" "quickcheck-th-ok";
  };
}
