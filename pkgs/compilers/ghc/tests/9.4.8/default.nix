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
        test "$(bounded ${ghc} --numeric-version)" = '9.4.8'
        test "$(bounded ${ghc} --print-libdir)" = '${package}/${spec.sourceLayout.topDirectory}'
        bounded ${ghc} --info > ghc-info.txt
        ${tools.grep}/bin/grep -E '"Use LibFFI",[[:space:]]*"${
          if features.libffiAdjustors then "YES" else "NO"
        }"' ghc-info.txt >&2
        bounded ${ghcPkg} --global check >&2
        bounded ${ghcPkg} field rts library-dirs --simple-output > rts-library-dirs.txt
        ${tools.grep}/bin/grep -F '${spec.numactl}/lib' rts-library-dirs.txt >&2
        test -s '${package}/${spec.sourceLayout.topDirectory}/rts/include/HsFFI.h'
        for id in base-4.17.2.1 ghc-bignum-1.3 integer-gmp-1.1 Cabal-3.8.1.0 Cabal-syntax-3.8.1.0 system-cxx-std-lib-1.0 ghc-9.4.8; do
          test -n "$(bounded ${ghcPkg} --simple-output list "$id")"
        done
        bounded ${ghcPkg} field ghc-bignum extra-libraries --simple-output > bignum.txt
        ${
          if features.backend == "gmp" then
            ''
              ${tools.grep}/bin/grep -w gmp bignum.txt >&2
              bounded ${ghcPkg} field ghc-bignum ld-options --simple-output > bignum-link.txt
              ${tools.grep}/bin/grep -F -- '-Wl,-rpath,${spec.gmp}/lib' bignum-link.txt >&2
            ''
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
            cp ${../9.0.2/Main.hs} Main.hs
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
        mkdir cxx
        cat > cxx/Main.hs <<'HASKELL'
        {-# LANGUAGE ForeignFunctionInterface #-}
        import Foreign.C.Types (CInt (..))
        foreign import ccall "answer" answer :: IO CInt
        main :: IO ()
        main = answer >>= print
        HASKELL
        cat > cxx/answer.cpp <<'CPP'
        #include <string>
        extern "C" int answer() { return std::stoi(std::string("42")); }
        CPP
        (
          cd cxx
          bounded ${ghc} -c answer.cpp -o answer.o >&2
          bounded ${ghc} --make -package system-cxx-std-lib Main.hs answer.o -o main >&2
          test "$(bounded ./main)" = 42
        )
        printf '%s\n' ghc-consumers-ok
      '';
      expected = "ghc-consumers-ok";
    };
    tooling = {
      tools = [ tools.grep ];
      script = env + ''
        cp ${../9.0.2/Main.hs} Main.hs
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
        -- | A documented answer. The identifier 'δMissing' is deliberately out of scope.
        answer :: Int
        answer = 42
        HASKELL
        mkdir html
        bounded ${package}/bin/haddock --version > haddock-version.txt
        ${tools.grep}/bin/grep -F 'Haddock version 2.27.0' haddock-version.txt >&2
        bounded ${package}/bin/haddock --html --hyperlinked-source --quickjump --built-in-themes \
          -o html Documented.hs > haddock.log 2>&1 || { cat haddock.log >&2; exit 1; }
        ${tools.grep}/bin/grep -F "Warning: 'δMissing' is out of scope." haddock.log >&2
        test -s html/doc-index.json
        test -s html/linuwial.css
        test -s html/src/Documented.html
        ${tools.grep}/bin/grep -oF 'A documented answer' html/Documented.html >&2
        test "$(bounded ${package}/bin/hpc version)" = 'hpc tools, version 0.68'
        mkdir heap-postscript
        (
          cd heap-postscript
          cp ${../8.8.4/HeapProfile.hp} profile.hp
          bounded ${package}/bin/hp2ps profile.hp >&2
          ${tools.grep}/bin/grep -Fx '%!PS-Adobe-2.0' profile.ps >&2
          ${tools.grep}/bin/grep -Fx '%%Title: TVP heap profile' profile.ps >&2
          ${tools.grep}/bin/grep -Fx showpage profile.ps >&2
        )
        # Native foreign-C preprocessing must retain #16737's forwarded
        # macros/headers while exposing their ordinary driver spellings to
        # the active hardening policy. Unknown forwarding stays rejected.
        mkdir foreign-preprocessor
        (
          cd foreign-preprocessor
          cp ${../8.8.4/ForeignPreprocess.c} ForeignPreprocess.c
          cp ${../8.8.4/ForeignPreprocess.hs} Main.hs
          mkdir "joined headers" "paired headers"
          cp ${../8.8.4/ForeignPreprocessJoined.h} "joined headers/ForeignPreprocessJoined.h"
          cp ${../8.8.4/ForeignPreprocessPaired.h} "paired headers/ForeignPreprocessPaired.h"
          cp ${../8.8.4/ForeignPreprocessForced.h} "forced header.h"
          bounded ${ghc} -c ForeignPreprocess.c -o foreign.o \
            -optP-DTVP_JOINED=20 -optP-D -optPTVP_PAIRED=22 \
            -optP-DTVP_REMOVED_JOINED=1 -optP-UTVP_REMOVED_JOINED \
            -optP-D -optPTVP_REMOVED_PAIRED=1 -optP-U -optPTVP_REMOVED_PAIRED \
            -optP-DTVP_ORDER=7 -optP-UTVP_ORDER -optP-DTVP_ORDER=42 \
            -optP-I"$PWD/joined headers" -optP-I -optP"$PWD/paired headers" \
            -optP-include -optP"$PWD/forced header.h" >&2
          bounded ${ghc} --make -hide-all-packages \
            -package base-4.17.2.1 Main.hs foreign.o -o foreign-consumer >&2
          test "$(bounded ./foreign-consumer)" = ghc-foreign-preprocessor-ok
          if bounded ${ghc} -c ForeignPreprocess.c \
            -optP-undef -o rejected.o > rejected.stdout 2> rejected.stderr; then
            printf '%s\n' 'GHC unexpectedly bypassed the opaque preprocessor guard.' >&2
            exit 1
          else
            status=$?
            test "$status" = 1
          fi
          test ! -e rejected.o
          ${tools.grep}/bin/grep -F \
            'TVP consumer hardening: opaque specs/plugin/preprocessor options are unsupported with an active policy' \
            rejected.stderr >&2
          printf '%s\n' ghc-foreign-preprocessor-ok >&2
        )
        printf '%s\n' ghc-tooling-ok
      '';
      expected = "ghc-tooling-ok";
    };
  };
}
