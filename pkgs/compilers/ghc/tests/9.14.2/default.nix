{
  package,
  context,
  lib,
  ...
}:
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
        test "$(bounded ${ghc} --numeric-version)" = '9.14.2'
        test "$(bounded ${ghc} --print-libdir)" = '${package}/${spec.sourceLayout.topDirectory}'
        bounded ${ghc} --info > ghc-info.txt
        grep -E '"Use LibFFI",[[:space:]]*"${
          if features.libffiAdjustors then "YES" else "NO"
        }"' ghc-info.txt >&2
        grep -E '"Support SMP",[[:space:]]*"${if features.smp then "YES" else "NO"}"' ghc-info.txt >&2
        grep -E '"Semaphore version",[[:space:]]*"2"' ghc-info.txt >&2
        bounded ${ghcPkg} --global check >&2
        for id in base-4.22.1.0 ghc-bignum-1.4 integer-gmp-1.1 ghc-internal-9.1402.0 \
          Cabal-3.16.1.0 Cabal-syntax-3.16.1.0 semaphore-compat-2.0.1 system-cxx-std-lib-1.0 ghc-9.14.2; do
          test -n "$(bounded ${ghcPkg} --simple-output list "$id")"
        done
        bounded ${ghcPkg} field rts include-dirs --simple-output > rts-includes.txt
        ffiHeader=
        read -r -a rtsIncludes < rts-includes.txt
        for directory in "''${rtsIncludes[@]}"; do
          if test -s "$directory/HsFFI.h"; then ffiHeader=$directory/HsFFI.h; break; fi
        done
        test -n "$ffiHeader"
        bounded ${ghcPkg} field rts library-dirs --simple-output > rts-library-dirs.txt
        grep -F '${spec.numactl}/lib' rts-library-dirs.txt >&2
        bounded ${ghcPkg} field rts extra-libraries --simple-output > rts-libraries.txt
        grep -w numa rts-libraries.txt >&2
        grep -w ffi rts-libraries.txt >&2
        for library in bfd iberty sframe z zstd; do
          grep -w "$library" rts-libraries.txt >&2
        done
        ${
          if features.ipeDataCompression then
            ''
              grep -w zstd rts-libraries.txt >&2
            ''
          else
            ""
        }
        bounded ${ghcPkg} field ghc-internal extra-libraries --simple-output > gmp-libraries.txt
        ${
          if features.backend == "gmp" then
            ''
              grep -w gmp gmp-libraries.txt >&2
              bounded ${ghcPkg} field ghc-internal library-dirs --simple-output > gmp-dirs.txt
              grep -F '${spec.gmp}/lib' gmp-dirs.txt >&2
            ''
          else
            ''
              if grep -w gmp gmp-libraries.txt >&2; then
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
        for way in vanilla profiled dynamic debug; do
          mkdir "$way"
          (
            cd "$way"
            cp ${../9.0.2/Main.hs} Main.hs
            flags=()
            rts=()
            case "$way" in
              profiled) flags=(-prof -fprof-auto); rts=(-p) ;;
              dynamic) flags=(-dynamic) ;;
              debug) flags=(-debug) ;;
            esac
            bounded ${ghc} --make -O -threaded -rtsopts "''${flags[@]}" Main.hs -o main >&2
            test "$(bounded ./main +RTS "''${rts[@]}" --numa=1 ${
              if features.smp then "-N2" else ""
            } -RTS)" = 42
            if test "$way" = profiled; then
              grep -F 'COST CENTRE' main.prof >&2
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
        ${lib.optionalString features.textSimdutf ''
          mkdir simdutf
          (
            cd simdutf
            bounded ${ghc} --make -package text ${./SimdUtf.hs} -outputdir . -o validate >&2
            bounded ./validate
          )
        ''}
        ${
          if features.ipeDataCompression then
            ''
              cp ${../9.12.4/InfoTable.hs} InfoTable.hs
              bounded ${ghc} --make -O0 -g3 -finfo-table-map -fdistinct-constructor-tables InfoTable.hs -o info-table >&2
              test "$(bounded ./info-table)" = ghc-ipe-ok
            ''
          else
            ""
        }
        printf '%s\n' ghc-consumers-ok
      '';
      expected = "ghc-consumers-ok";
    };
    tooling = {
      tools = [ tools.grep ];
      script = env + ''
        ${
          if features.externalInterpreter then
            ''
              printf '%s\n' 'module Interpreted where' 'answer :: Int' 'answer = 42' > Interpreted.hs
              test "$(bounded ${ghc} -v0 -ignore-dot-ghci -fexternal-interpreter Interpreted.hs -e 'print answer')" = 42
            ''
          else
            ""
        }
        ${
          if features.llvmBackend then
            ''
              cp ${../9.0.2/Main.hs} Main.hs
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
        grep -F 'Haddock version 2.33.1' haddock-version.txt >&2
        bounded ${package}/bin/haddock --html --hyperlinked-source --quickjump --built-in-themes \
          -o html Documented.hs > haddock.log 2>&1 || { cat haddock.log >&2; exit 1; }
        grep -F "Warning: 'δMissing' is out of scope." haddock.log >&2
        test -s html/doc-index.json
        test -s html/src/Documented.html
        grep -oF 'A documented answer' html/Documented.html >&2
        test "$(bounded ${package}/bin/hpc version)" = 'hpc tools, version 0.69'
        cp ${../8.8.4/HeapProfile.hp} profile.hp
        bounded ${package}/bin/hp2ps profile.hp >&2
        grep -Fx '%!PS-Adobe-2.0' profile.ps >&2
        grep -Fx '%%Title: TVP heap profile' profile.ps >&2
        grep -Fx showpage profile.ps >&2
        mkdir jobserver
        (
          cd jobserver
          cp ${./Jobserver.hs} Jobserver.hs
          bounded ${ghc} --make -threaded -package semaphore-compat -package process \
            -outputdir server-obj Jobserver.hs -o server >&2
          test "$(TMPDIR=. bounded ./server ${ghc})" = ghc-jobserver-ok
        )
        printf '%s\n' ghc-tooling-ok
      '';
      expected = "ghc-tooling-ok";
    };
  };
}
