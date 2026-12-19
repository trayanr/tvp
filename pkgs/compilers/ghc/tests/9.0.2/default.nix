{ package, context, ... }:
let
  spec = package.specification;
  tools = spec.base.tools;
  features = spec.buildFeatures;
  ghc = "${package}/bin/ghc";
  ghcPkg = "${package}/bin/ghc-pkg";
  env = ''
    export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home"
    mkdir -p "$HOME"
    unset GHC_ENVIRONMENT GHC_PACKAGE_PATH GHCRTS LD_LIBRARY_PATH
    bounded() { ${tools.coreutils}/bin/timeout --kill-after=5s 120s "$@"; }
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [ tools.grep ];
      script = env + ''
        test "$(bounded ${ghc} --numeric-version)" = '9.0.2'
        test "$(bounded ${ghc} --print-libdir)" = '${package}/${spec.sourceLayout.topDirectory}'
        bounded ${ghcPkg} --global check >&2
        for id in base-4.15.1.0 ghc-bignum-1.1 integer-gmp Cabal-3.4.1.0 ghc-9.0.2; do
          test -n "$(bounded ${ghcPkg} --simple-output list "$id")"
        done
        bounded ${ghcPkg} field ghc-bignum extra-libraries --simple-output > bignum.txt
        ${
          if features.backend == "gmp" then
            "${tools.grep}/bin/grep -w gmp bignum.txt >&2"
          else
            ''
              if ${tools.grep}/bin/grep -w gmp bignum.txt >&2; then
                printf '%s\n' 'The native bignum profile links GMP.' >&2
                exit 1
              fi
            ''
        }
        printf '%s\n' ghc-interfaces-ok
      '';
      expected = "ghc-interfaces-ok";
    };
    consumers = {
      tools = [ tools.grep ];
      script = env + ''
        for way in vanilla profiled dynamic; do
          mkdir "$way"
          (
            cd "$way"
            cp ${./Main.hs} Main.hs
            flags=()
            rts=()
            case "$way" in
              profiled) flags=(-prof -fprof-auto); rts=(-p) ;;
              dynamic) flags=(-dynamic) ;;
            esac
            bounded ${ghc} --make -O -threaded -rtsopts "''${flags[@]}" Main.hs -o main >&2
            test "$(bounded ./main +RTS "''${rts[@]}" --numa=1 ${
              if features.smp then "-N2" else ""
            } -RTS)" = 42
            if test "$way" = profiled; then
              ${tools.grep}/bin/grep -F 'COST CENTRE' main.prof >&2
            fi
          )
        done
        printf '%s\n' ghc-consumers-ok
      '';
      expected = "ghc-consumers-ok";
    };
    tooling = {
      tools = [ tools.grep ];
      script = env + ''
        cp ${./Main.hs} Main.hs
        printf '%s\n' 'module Interpreted where' 'answer :: Int' 'answer = 42' > Interpreted.hs
        test "$(bounded ${ghc} -v0 -ignore-dot-ghci -fexternal-interpreter Interpreted.hs -e 'print answer')" = 42
        ${
          if features.llvmBackend then
            ''
              bounded ${ghc} --make -O -fllvm -keep-llvm-files Main.hs -o main >&2
              test -s Main.ll
              test "$(bounded ./main)" = 42
            ''
          else
            ""
        }
        cat > Documented.hs <<'HASKELL'
        -- | Installed Haddock fixture.
        module Documented (answer) where
        -- | A documented answer.
        answer :: Int
        answer = 42
        HASKELL
        mkdir html
        bounded ${package}/bin/haddock --html --hyperlinked-source --quickjump --built-in-themes \
          -o html Documented.hs >&2
        test -s html/doc-index.json
        test -s html/linuwial.css
        test -s html/src/Documented.html
        ${tools.grep}/bin/grep -oF 'A documented answer' html/Documented.html >&2
        printf '%s\n' ghc-tooling-ok
      '';
      expected = "ghc-tooling-ok";
    };
  };
}
