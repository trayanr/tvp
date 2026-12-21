{ package, context, ... }:
let
  spec = package.specification;
  tools = spec.base.tools;
  layout = spec.sourceLayout;
  features = spec.buildFeatures;
  ghc = "${package}/${layout.executable}";
  ghcPkg = "${package}/${layout.packageManager}";
  comparison = "${package}/${layout.sourceComparisonDirectory}";
  environment = ''
    export LC_ALL=C LANG=C TZ=UTC0 TERM=dumb
    export TERMINFO=${spec.ncurses}/share/terminfo TERMINFO_DIRS=${spec.ncurses}/share/terminfo
    export HOME="$PWD/home"
    mkdir -p "$HOME"
    unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [
        tools.grep
        tools.findutils
        tools.binutils
        tools.diffutils
        tools.patch
      ];
      script = environment + ''
        test "$(${ghc} --numeric-version)" = '6.10.4'
        test "$(${ghcPkg} --version)" = 'GHC package manager version 6.10.4'
        test -x ${package}/${layout.nativeExecutable}
        test -x ${package}/${layout.nativePackageManager}
        # Upstream Cabal preserves a trailing /. in this wrapper's libdir.
        top="$(${tools.coreutils}/bin/readlink -f -- "$(${ghc} --print-libdir)")"
        test "$top" = '${package}/${layout.topDirectory}'
        for name in ${builtins.concatStringsSep " " features.enabledPackages}; do
          ${ghcPkg} --simple-output list "$name" > package.txt
          ${tools.grep}/bin/grep -E "(^| )$name-[0-9]" package.txt >&2
        done
        for packageId in \
          ghc-6.10.4 ghc-prim-0.1.0.0 integer-0.1.0.1 \
          base-4.1.0.0 base-3.0.3.1 syb-0.1.0.1 \
          array-0.2.0.0 containers-0.2.0.1 bytestring-0.9.1.4 \
          directory-1.0.0.3 process-1.0.1.1 filepath-1.1.0.2 \
          packedstring-0.1.0.1 old-locale-1.0.0.1 old-time-1.0.0.2 \
          pretty-1.0.1.0 random-1.0.0.1 unix-2.3.2.0 haskell98-1.0.1.0 \
          template-haskell-2.3.0.1 Cabal-1.6.0.3 hpc-0.5.0.3 \
          extensible-exceptions-0.1.1.0 ghc-mtl-1.1.0.2 utf8-string-0.3.4 \
          terminfo-0.3.1 haskeline-0.6.1.5 \
          HUnit-1.2.0.3 QuickCheck-1.2.0.0 haskell-src-1.0.1.3 html-1.0.1.2 \
          mtl-1.1.0.2 network-2.2.1.2 parallel-1.1.0.1 parsec-2.1.0.1 \
          regex-base-0.72.0.2 regex-compat-0.71.0.1 regex-posix-0.72.0.3 \
          stm-2.1.1.2 time-1.1.4 xhtml-3000.2.0.1 \
          dph-base-0.3 dph-prim-interface-0.3 dph-prim-seq-0.3 \
          dph-prim-par-0.3 dph-seq-0.3 dph-par-0.3; do
          ${ghcPkg} --simple-output list "$packageId" > package-version.txt
          ${tools.grep}/bin/grep -E "(^| )$packageId( |$)" package-version.txt >&2
        done
        # Both packages provide Control.Monad.State. The ordinary mtl remains
        # public; the compiler's helper is available by explicit selection.
        ${ghcPkg} field ghc-mtl exposed > helper-exposed.txt
        ${tools.grep}/bin/grep -E '^exposed: False$' helper-exposed.txt >&2
        ${ghcPkg} field mtl exposed > mtl-exposed.txt
        ${tools.grep}/bin/grep -E '^exposed: True$' mtl-exposed.txt >&2
        ${ghcPkg} field terminfo extra-libraries > terminal-libraries.txt
        ${tools.grep}/bin/grep -w '${features.terminalLibrary}' terminal-libraries.txt >&2
        ${ghcPkg} field terminfo library-dirs > terminal-dirs.txt
        ${tools.grep}/bin/grep -F '${spec.ncurses}/lib' terminal-dirs.txt >&2
        ${ghcPkg} field terminfo ld-options > terminal-ld-options.txt
        ${tools.grep}/bin/grep -F -- '-Wl,-rpath,${spec.ncurses}/lib' terminal-ld-options.txt >&2
        ${ghcPkg} field rts library-dirs > rts-library-dirs.txt
        ${tools.grep}/bin/grep -F '${spec.gmp}/lib' rts-library-dirs.txt >&2
        ${ghcPkg} field rts ld-options > rts-ld-options.txt
        ${tools.grep}/bin/grep -F -- '-Wl,-rpath,${spec.gmp}/lib' rts-ld-options.txt >&2
        ${ghcPkg} field rts extra-libraries > rts-extra-libraries.txt
        ${tools.grep}/bin/grep -w ffi rts-extra-libraries.txt >&2
        for header in HsTime.h HsTimeConfig.h; do
          oldTimeHeader=$(find "$top" -path "*/old-time-1.0.0.2/include/$header" -print -quit)
          timeHeader=$(find "$top" -path "*/time-1.1.4/include/$header" -print -quit)
          test -s "$oldTimeHeader"
          test -s "$timeHeader"
        done
        find "$top" -type f -name '*.a' > archives.txt
        for way in ${builtins.concatStringsSep " " features.runtimeWays}; do
          ${tools.grep}/bin/grep -E "/libHSrts_$way[.]a$" archives.txt >&2
        done
        for way in ${builtins.concatStringsSep " " features.libraryWays}; do
          ${tools.grep}/bin/grep -E "/libHSbase-4[.]1[.]0[.]0_$way[.]a$" archives.txt >&2
        done
        prelude=$(find "$top" -path '*/base-4.1.0.0/Prelude.hi' -print -quit)
        test -s "$prelude"
        ${ghc} --show-iface "$prelude" > prelude.iface
        ${tools.grep}/bin/grep -F Prelude prelude.iface >&2
        unixLibrary=$(find "$top" -type f -name libHSunix-2.3.2.0.a -print -quit)
        test -s "$unixLibrary"
        ${tools.binutils}/bin/nm -g --defined-only "$unixLibrary" > unix-symbols.txt
        ${tools.grep}/bin/grep -E '[[:space:]]T[[:space:]]pPrPr_disableITimers$' unix-symbols.txt >&2
        cp -r ${comparison}/shipped comparison
        chmod -R u+w comparison
        (
          cd comparison
          ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${./generated-eof-backport.patch} > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
          cat patch.log >&2
          if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
        )
        # Exact token comparisons for all eight Happy parsers and four Alex
        # lexers. Only the established location/blank-line normalization is
        # allowed; a different generator version never waives a mismatch.
        normalize() {
          ${tools.grep}/bin/grep -v -E \
            -e '^[[:space:]]*$' \
            -e '^\{-# LINE [0-9]+ "[^"]*" #-\}$' \
            -e '^# [0-9]+ "[^"]*"( [0-9]+)*$' "$1"
        }
        count=0
        for source in ${builtins.concatStringsSep " " features.generatedSources}; do
          test -s "comparison/$source"
          test -s '${comparison}/regenerated/'"$source"
          normalize "comparison/$source" > shipped.norm
          normalize '${comparison}/regenerated/'"$source" > regenerated.norm
          ${tools.diffutils}/bin/diff -u shipped.norm regenerated.norm >&2
          printf 'strict regenerated source agrees: %s\n' "$source" >&2
          count=$((count + 1))
        done
        test "$count" = 12
        printf '%s\n' ghc-interfaces-ok
      '';
      expected = "ghc-interfaces-ok";
    };
    consumers = {
      tools = [
        tools.grep
        tools.gnutar
        tools.gzip
      ];
      script = environment + ''
        export TVP_EXPECTED_SYSTEM_SHELL=${spec.runtime.shell}/bin/bash
        export TVP_SYSTEM_READLINK=${tools.coreutils}/bin/readlink
        # Keep both the parallel collector and threaded profiling invariants.
        for selectorMode in parallel profiled; do
          mkdir "selector-gc-$selectorMode"
          (
            cd "selector-gc-$selectorMode"
            cp ${./SelectorGC.hs} Main.hs
            selectorFlags=()
            selectorRts=(-N2)
            if test "$selectorMode" = profiled; then
              selectorFlags=(-prof -auto-all)
              selectorRts=(-N1 -p)
            fi
            ${ghc} +RTS -K50M -RTS --make -O -threaded -debug "''${selectorFlags[@]}" \
              -hide-all-packages -package base-4.1.0.0 Main.hs -o selector-gc >&2
            test "$(./selector-gc +RTS "''${selectorRts[@]}" -RTS)" = ghc-selector-gc-ok
          )
        done
        for mode in vanilla profiling debug debug-profiling ${
          if features.ticky then "ticky debug-ticky" else ""
        } threaded threaded-debug ${
          if features.threadedProfiling then "threaded-profiling threaded-debug-profiling" else ""
        }; do
          mkdir "$mode"
          cp ${./Consumer.hs} "$mode/Main.hs"
          flags=()
          rts=()
          export TVP_GHC_SMP=NO
          case "$mode" in
            profiling) flags=(-prof -auto-all); rts=(-p) ;;
            debug) flags=(-debug) ;;
            debug-profiling) flags=(-debug -prof -auto-all); rts=(-p) ;;
            ticky) flags=(-ticky); rts=(-rconsumer.ticky) ;;
            debug-ticky) flags=(-debug -ticky); rts=(-rconsumer.ticky) ;;
            threaded) flags=(-threaded) ;;
            threaded-debug) flags=(-threaded -debug) ;;
            threaded-profiling) flags=(-threaded -prof -auto-all); rts=(-p) ;;
            threaded-debug-profiling) flags=(-threaded -debug -prof -auto-all); rts=(-p) ;;
          esac
          (
            cd "$mode"
            printf 'ghc: installed %s consumer %s\n' '${features.profile}' "$mode" >&2
            ${ghc} +RTS -K50M -RTS --make -O -fglasgow-exts "''${flags[@]}" \
              -hide-all-packages -package base-4.1.0.0 -package array -package bytestring \
              -package containers -package syb -package packedstring -package filepath \
              -package directory -package process -package old-locale -package old-time \
              -package pretty -package random -package parallel -package stm -package extensible-exceptions \
              -package haskell-src -package network -package parsec -package QuickCheck \
              -package unix -package mtl -package regex-compat -package regex-posix \
              -package Cabal -package HUnit -package time -package html -package xhtml \
              Main.hs -o consumer >&2
            run_consumer() {
              printf 'ghc: runtime %s +RTS %s\n' "$mode" "$*" >&2
              ./consumer +RTS "$@" -RTS > runtime.stdout 2> runtime.stderr || { cat runtime.stderr >&2; exit 1; }
              cat runtime.stderr >&2
              test "$(cat runtime.stdout)" = ghc-consumer-ok || { cat runtime.stdout >&2; exit 1; }
            }
            case "$mode" in
              threaded*) ${
                if features.smp then
                  ''
                    case "$mode" in
                      *profiling)
                        # RtsFlags.c explicitly rejects N>1 with PROFILING.
                        # Keep the working threaded profile and its rejection
                        # boundary, rather than claim parallel profiling works.
                        if ./consumer +RTS "''${rts[@]}" -N2 -RTS > unsupported.stdout 2> unsupported.stderr; then
                          printf '%s\n' 'Profiling unexpectedly accepted multiple capabilities.' >&2
                          exit 1
                        fi
                        ${tools.grep}/bin/grep -F 'only -N1 is supported with profiling' unsupported.stderr >&2
                        rts+=(-N1)
                        ;;
                      *)
                        # forkProcess requires N1; retain that check alongside
                        # a separate N2 execution of the other SMP assertions.
                        run_consumer "''${rts[@]}" -N1
                        export TVP_GHC_SMP=YES
                        rts+=(-N2)
                        ;;
                    esac
                  ''
                else
                  ":"
              } ;;
            esac
            run_consumer "''${rts[@]}"
            case "$mode" in
              *profiling)
                test -s consumer.prof
                ${tools.grep}/bin/grep -F 'COST CENTRE' consumer.prof >&2
                ${tools.grep}/bin/grep -F 'total time' consumer.prof >&2
                ;;
              *ticky)
                test -s consumer.ticky
                # This era instruments entries; its allocation counters are
                # upstream stubs and must not be reported as tested counters.
                ${tools.grep}/bin/grep -E 'ENTERS: [1-9][0-9]*' consumer.ticky >&2
                ;;
            esac
          )
        done
        mkdir base3 haskell98 helpers helper-state integer-zero
        (
          cd base3
          cp ${./Base3.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-3.0.3.1 Main.hs -o base3 >&2
          test "$(./base3)" = ghc-base3-ok
        )
        (
          cd haskell98
          cp ${./Haskell98.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.1.0.0 \
            -package haskell98 Main.hs -o haskell98 >&2
          test "$(./haskell98)" = ghc-haskell98-ok
        )
        (
          cd helpers
          cp ${./Helpers.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.1.0.0 \
            -package utf8-string -package terminfo -package haskeline Main.hs -o helpers >&2
          printf '%s\n' native-42 | ./helpers > helpers.stdout
          test "$(cat helpers.stdout)" = ghc-helpers-ok
        )
        (
          cd helper-state
          cp ${./GhcMtl.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.1.0.0 \
            -package ghc-mtl Main.hs -o helper-state >&2
          test "$(./helper-state)" = ghc-mtl-ok
        )
        for backend in seq par; do
          mkdir "dph-$backend"
          (
            cd "dph-$backend"
            cp ${./DataParallel.hs} Main.hs
            cp ${./Vectorised.hs} Vectorised.hs
            ${ghc} +RTS -K50M -RTS --make -O -threaded "-fdph-$backend" \
              -hide-all-packages -package base-4.1.0.0 \
              "-package" "dph-$backend" "-package" "dph-prim-$backend" \
              Main.hs -o data-parallel >&2
            test "$(./data-parallel +RTS -N2 -RTS)" = ghc-dph-ok
          )
        done
        (
          cd integer-zero
          tar -xzf ${spec.referenceSource} --strip-components=1 --wildcards '*/common/test/GmpZero.hs'
          cp common/test/GmpZero.hs Main.hs
          ${ghc} +RTS -K50M -RTS --make -O -package base-4.1.0.0 Main.hs -o integer-zero >&2
          test "$(./integer-zero)" = '(2400000,0)'
        )
        printf '%s\n' ghc-consumers-ok
      '';
      expected = "ghc-consumers-ok";
    };
    tooling = {
      tools = [ tools.grep ];
      script = environment + ''
        mkdir hsc2hs api via-c callback coverage documentation
        (
          cd hsc2hs
          cp ${../Constants.hsc} Constants.hsc
          cp ${../ConstantsMain.hs} Main.hs
          ${package}/${layout.hsc2hs} -v Constants.hsc >&2
          test -s Constants.hs
          ${ghc} +RTS -K50M -RTS --make -O -package base-4.1.0.0 Main.hs -o constants >&2
          test "$(./constants)" = ghc-hsc2hs-ok
        )
        (
          cd api
          cp ${./CompilerApi.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make ${
            if features.compilerProfiling then "-prof -auto-all" else ""
          } -package base-4.1.0.0 -package ghc Main.hs -o api >&2
          test "$(./api '${package}/${layout.topDirectory}')" = ghc-api-ok
        )
        (
          cd via-c
          cp ${../Backend.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -v -O2 -fvia-C -split-objs \
            -package base-4.1.0.0 Main.hs -o via-c >build.stdout 2>build.stderr || { cat build.stderr >&2; exit 1; }
          cat build.stderr >&2
          ${tools.grep}/bin/grep -F '/ghc-asm' build.stderr >&2
          ${tools.grep}/bin/grep -F '/ghc-split' build.stderr >&2
          ${tools.grep}/bin/grep -F -- '-fno-ipa-icf-functions' build.stderr >&2
          ${tools.grep}/bin/grep -F -- '-fcommon' build.stderr >&2
          test "$(./via-c)" = '42'
        )
        ${
          if features.nativeCodeGenerator then
            ''
              mkdir native
              (
                cd native
                cp ${../Backend.hs} Main.hs
                ${ghc} +RTS -K50M -RTS --make -O -fasm ${
                  if features.splitObjects then "-split-objs" else ""
                } -package base-4.1.0.0 Main.hs -o native >&2
                test "$(./native)" = '42'
              )
            ''
          else
            ""
        }
        (
          cd callback
          cp ${./Callback.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -O -package base-4.1.0.0 Main.hs -o callback >&2
          test "$(./callback)" = ghc-callback-ok
        )
        ${
          if features.ghci then
            ''
              test "$(${ghc} -v0 -ignore-dot-ghci -e 'putStrLn "ghc-interpreter-ok"')" = ghc-interpreter-ok
              mkdir debugger
              (
                cd debugger
                cp ${./Debuggee.hs} Debuggee.hs
                printf '%s\n' ':break twice' ':main' ':continue' ':quit' > commands.ghci
                ${ghc} --interactive -v0 -ignore-dot-ghci Debuggee.hs < commands.ghci >debugger.stdout 2>debugger.stderr
                cat debugger.stderr >&2
                ${tools.grep}/bin/grep -E 'Breakpoint [0-9]+ activated at' debugger.stdout >&2
                ${tools.grep}/bin/grep -F 'Stopped at' debugger.stdout >&2
                ${tools.grep}/bin/grep -x '42' debugger.stdout >&2
              )
            ''
          else
            ""
        }
        ${
          if features.templateHaskell then
            ''
              mkdir template-haskell
              (
                cd template-haskell
                cp ${../TemplateHaskell.hs} Main.hs
                ${ghc} +RTS -K50M -RTS --make -XTemplateHaskell \
                  -package base-4.1.0.0 -package template-haskell Main.hs -o th >&2
                test "$(./th)" = '42'
              )
            ''
          else
            ""
        }
        (
          cd coverage
          cp ${./Covered.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -fhpc -hpcdir .hpc \
            -package base-4.1.0.0 Main.hs -o covered >&2
          test "$(./covered)" = '42'
          test -s covered.tix
          test "$(${package}/${layout.hpc} version)" = 'hpc tools, version 0.6'
          ${package}/${layout.hpc} report covered --hpcdir=.hpc > coverage.txt
          ${tools.grep}/bin/grep -E '[1-9][0-9]*%[[:space:]]+expressions used' coverage.txt >&2
        )
        (
          cd documentation
          cp ${./Documented.hs} Documented.hs
          ${package}/${layout.haddock} --version > version.txt
          ${tools.grep}/bin/grep -F 'Haddock version 2.4.2' version.txt >&2
          # Haddock2.4 writes into an existing directory; Cabal creates it
          # before calling --odir too. Keep installed compiler/data defaults.
          mkdir html
          ${package}/${layout.haddock} --html -o html Documented.hs >&2
          test -s html/Documented.html
          test -s html/haddock.css
          ${tools.grep}/bin/grep -F 'A documented answer' html/Documented.html >&2
        )
        ${
          if features.compilerProfiling then
            ''
              mkdir compiler-profile
              (
                cd compiler-profile
                cp ${../Backend.hs} Main.hs
                ${ghc} +RTS -K50M -p -RTS --make -O Main.hs -o answer >&2
                test "$(./answer)" = 42
                test -s ghc.prof
                ${tools.grep}/bin/grep -F 'COST CENTRE' ghc.prof >&2
              )
            ''
          else
            ""
        }
        printf '%s\n' ghc-tooling-ok
      '';
      expected = "ghc-tooling-ok";
    };
  };
}
