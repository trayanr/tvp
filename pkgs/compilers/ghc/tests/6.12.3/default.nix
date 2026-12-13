{ package, context, ... }:
let
  spec = package.specification;
  tools = spec.base.tools;
  layout = spec.sourceLayout;
  features = spec.buildFeatures;
  ghc = "${package}/${layout.executable}";
  ghcPkg = "${package}/${layout.packageManager}";
  comparison = "${package}/${layout.sourceComparisonDirectory}";
  integerLibrary = spec.integerLibrary;
  environment = ''
    export LC_ALL=C LANG=C TZ=UTC0 TERM=dumb
    export TERMINFO=${spec.ncurses}/share/terminfo TERMINFO_DIRS=${spec.ncurses}/share/terminfo
    export HOME="$PWD/home"
    mkdir -p "$HOME"
    unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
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
        test "$(${ghc} --numeric-version)" = 6.12.3
        test "$(${ghcPkg} --version)" = 'GHC package manager version 6.12.3'
        test -x ${package}/${layout.nativeExecutable}
        test -x ${package}/${layout.nativePackageManager}
        top="$(${tools.coreutils}/bin/readlink -f -- "$(${ghc} --print-libdir)")"
        test "$top" = '${package}/${layout.topDirectory}'
        test -d '${package}/${layout.packageDatabase}'
        test -s '${package}/${layout.packageDatabase}/package.cache'
        for packageId in \
          ghc-6.12.3 ghc-prim-0.2.0.0 ffi-1.0 \
          ${
            if integerLibrary == "integer-simple" then "integer-simple-0.1.0.0" else "integer-gmp-0.2.0.1"
          } \
          base-4.2.0.2 base-3.0.3.2 syb-0.1.0.2 \
          array-0.3.0.1 containers-0.3.0.0 bytestring-0.9.1.7 \
          directory-1.0.1.1 process-1.0.1.3 filepath-1.1.0.4 \
          old-locale-1.0.0.2 old-time-1.0.0.5 pretty-1.0.1.1 random-1.0.0.2 \
          unix-2.4.0.2 haskell98-1.0.1.1 template-haskell-2.4.0.1 \
          Cabal-1.8.0.6 hpc-0.5.0.5 extensible-exceptions-0.1.1.1 \
          ghc-binary-0.5.0.2 bin-package-db-0.0.0.0 mtl-1.1.0.2 \
          utf8-string-0.3.6 terminfo-0.3.1.1 haskeline-0.6.2.2 time-1.1.4 \
          dph-base-0.4.0 dph-prim-interface-0.4.0 dph-prim-seq-0.4.0 \
          dph-prim-par-0.4.0 dph-seq-0.4.0 dph-par-0.4.0; do
          ${ghcPkg} --simple-output list "$packageId" > package-version.txt
          ${tools.grep}/bin/grep -E "(^| )$packageId( |$)" package-version.txt >&2
        done
        ${ghcPkg} --simple-output list '${
          if integerLibrary == "integer-simple" then "integer-gmp" else "integer-simple"
        }' > other-integer.txt
        test ! -s other-integer.txt || test -z "$(cat other-integer.txt)"
        ${ghcPkg} field ghc-binary exposed > hidden.txt
        ${tools.grep}/bin/grep -E '^exposed: False$' hidden.txt >&2
        ${ghcPkg} field terminfo extra-libraries > terminal-libraries.txt
        ${tools.grep}/bin/grep -w '${features.terminalLibrary}' terminal-libraries.txt >&2
        ${ghcPkg} field terminfo library-dirs > terminal-dirs.txt
        ${tools.grep}/bin/grep -F '${spec.ncurses}/lib' terminal-dirs.txt >&2
        ${ghcPkg} field terminfo ld-options > terminal-ld-options.txt
        ${tools.grep}/bin/grep -F -- '-Wl,-rpath,${spec.ncurses}/lib' terminal-ld-options.txt >&2
        ${ghcPkg} field '${integerLibrary}' extra-libraries > integer-libraries.txt
        ${
          if integerLibrary == "integer-gmp" then
            ''
              ${tools.grep}/bin/grep -w gmp integer-libraries.txt >&2
              ${ghcPkg} field integer-gmp library-dirs > integer-dirs.txt
              ${tools.grep}/bin/grep -F '${spec.gmp}/lib' integer-dirs.txt >&2
              integerArchive="$top/integer-gmp-0.2.0.1/libHSinteger-gmp-0.2.0.1"
              ${tools.binutils}/bin/nm --undefined-only "$integerArchive.a" > integer-vanilla-imports.txt
              if ${tools.grep}/bin/grep -E '[[:space:]]U[[:space:]]CCCS$' integer-vanilla-imports.txt; then
                printf '%s\n' 'GHC vanilla Integer archive contains profiling-only RTS references' >&2
                exit 1
              fi
              ${tools.binutils}/bin/nm --undefined-only "''${integerArchive}_p.a" > integer-profiling-imports.txt
              ${tools.grep}/bin/grep -E '[[:space:]]U[[:space:]]CCCS$' integer-profiling-imports.txt >&2
            ''
          else
            ''
              if ${tools.grep}/bin/grep -w gmp integer-libraries.txt; then exit 1; fi
            ''
        }
        find "$top" -type f > installed-files.txt
        for way in ${builtins.concatStringsSep " " features.runtimeWays}; do
          case "$way" in
            v) suffix='[.]a' ;;
            dyn) suffix='-ghc6[.]12[.]3[.]so' ;;
            *_dyn) suffix="_''${way%_dyn}-ghc6[.]12[.]3[.]so" ;;
            *) suffix="_$way[.]a" ;;
          esac
          ${tools.grep}/bin/grep -E "/libHSrts$suffix$" installed-files.txt >&2
        done
        for way in ${builtins.concatStringsSep " " features.libraryWays}; do
          case "$way" in
            v) suffix='[.]a' ;;
            dyn) suffix='-ghc6[.]12[.]3[.]so' ;;
            *) suffix="_$way[.]a" ;;
          esac
          ${tools.grep}/bin/grep -E "/libHSbase-4[.]2[.]0[.]2$suffix$" installed-files.txt >&2
        done
        prelude=$(find "$top" -path '*/base-4.2.0.2/Prelude.hi' -print -quit)
        test -s "$prelude"
        ${ghc} --show-iface "$prelude" > prelude.iface
        ${tools.grep}/bin/grep -F Prelude prelude.iface >&2
        for header in HsTime.h HsTimeConfig.h; do
          oldTimeHeader=$(find "$top" -path "*/old-time-1.0.0.5/include/$header" -print -quit)
          timeHeader=$(find "$top" -path "*/time-1.1.4/include/$header" -print -quit)
          test -s "$oldTimeHeader"
          test -s "$timeHeader"
        done
        test -s "$top/template-hsc.h"
        ${
          if features.bfdDebugging then
            ''
              debugLibrary=$(find "$top" -name libHSrts_debug.a -print -quit)
              test -s "$debugLibrary"
              ${tools.binutils}/bin/nm --undefined-only "$debugLibrary" > debug-imports.txt
              ${tools.grep}/bin/grep -E '[[:space:]]U[[:space:]]bfd_openr$' debug-imports.txt >&2
            ''
          else
            ""
        }
        cp -r ${comparison}/shipped comparison
        chmod -R u+w comparison
        (
          cd comparison
          ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${./generated-eof-backport.patch} > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
          cat patch.log >&2
          if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
        )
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
        test "$count" = 10
        printf '%s\n' ghc-interfaces-ok
      '';
      expected = "ghc-interfaces-ok";
    };
    consumers = {
      tools = [
        tools.grep
        tools.binutils
      ];
      script = environment + ''
        export TVP_EXPECTED_SYSTEM_SHELL=${spec.runtime.shell}/bin/bash
        export TVP_SYSTEM_READLINK=${tools.coreutils}/bin/readlink
        mkdir eventlog-reader
        cp ${./Eventlog.hs} eventlog-reader/Main.hs
        (
          cd eventlog-reader
          ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.2.0.2 \
            -package bytestring -package ghc-binary Main.hs -o inspect-eventlog >&2
        )
        for mode in vanilla profiling debug debug-profiling ticky threaded threaded-debug \
          threaded-profiling threaded-debug-profiling dynamic threaded-dynamic \
          debug-dynamic threaded-debug-dynamic eventlog threaded-eventlog; do
          mkdir "$mode"
          cp ${./Consumer.hs} "$mode/Main.hs"
          (
            cd "$mode"
            flags=()
            rts=()
            export TVP_GHC_SMP=NO
            case "$mode" in
              profiling) flags=(-prof -auto-all); rts=(-p) ;;
              debug) flags=(-debug) ;;
              debug-profiling) flags=(-debug -prof -auto-all); rts=(-p) ;;
              ticky) flags=(-ticky); rts=(-rconsumer.ticky) ;;
              threaded) flags=(-threaded) ;;
              threaded-debug) flags=(-threaded -debug) ;;
              threaded-profiling) flags=(-threaded -prof -auto-all); rts=(-p) ;;
              threaded-debug-profiling) flags=(-threaded -debug -prof -auto-all); rts=(-p) ;;
              dynamic) flags=(-dynamic) ;;
              threaded-dynamic) flags=(-threaded -dynamic) ;;
              debug-dynamic) flags=(-debug -dynamic) ;;
              threaded-debug-dynamic) flags=(-threaded -debug -dynamic) ;;
              # 6.12 leaves TraceFlags.scheduler off unless explicitly requested.
              eventlog) flags=(-eventlog); rts=(-ls) ;;
              threaded-eventlog) flags=(-threaded -eventlog); rts=(-ls) ;;
            esac
            printf 'ghc: installed %s/%s consumer %s\n' '${features.profile}' '${integerLibrary}' "$mode" >&2
            ${ghc} +RTS -K50M -RTS --make -O "''${flags[@]}" \
              -hide-all-packages -package base-4.2.0.2 -package array -package bytestring \
              -package containers -package syb -package filepath -package directory \
              -package process -package old-locale -package old-time -package pretty \
              -package random -package extensible-exceptions -package unix -package mtl \
              -package Cabal -package time Main.hs -o consumer >&2
            run_consumer() {
              ${tools.coreutils}/bin/timeout --kill-after=5s 120s \
                ./consumer +RTS "$@" -RTS > runtime.stdout 2> runtime.stderr || {
                  status=$?
                  cat runtime.stderr >&2
                  printf 'ghc: consumer %s failed with status %s (120s runtime limit)\n' "$mode" "$status" >&2
                  exit "$status"
                }
              cat runtime.stderr >&2
              test "$(cat runtime.stdout)" = ghc-consumer-ok || { cat runtime.stdout >&2; exit 1; }
            }
            case "$mode" in
              threaded*profiling)
                # RtsFlags.c970 still explicitly rejects PROFILING with N>1.
                if ./consumer +RTS "''${rts[@]}" -N2 -RTS > unsupported.stdout 2> unsupported.stderr; then exit 1; fi
                ${tools.grep}/bin/grep -F 'only -N1 is supported with profiling' unsupported.stderr >&2
                rts+=(-N1)
                ;;
              threaded*)
                run_consumer "''${rts[@]}" -N1
                export TVP_GHC_SMP=YES
                rts+=(-N2)
                ;;
            esac
            run_consumer "''${rts[@]}"
            case "$mode" in
              *profiling)
                test -s consumer.prof
                ${tools.grep}/bin/grep -F 'COST CENTRE' consumer.prof >&2
                ;;
              ticky)
                test -s consumer.ticky
                ${tools.grep}/bin/grep -E 'ENTERS: [1-9][0-9]*' consumer.ticky >&2
                ;;
              *dynamic)
                ${tools.binutils}/bin/readelf -d consumer > dynamic.txt
                ${tools.grep}/bin/grep -E 'NEEDED.*libHSbase-4[.]2[.]0[.]2-ghc6[.]12[.]3[.]so' dynamic.txt >&2
                ${tools.grep}/bin/grep -F '${package}/' dynamic.txt >&2
                ;;
              *eventlog)
                test -s consumer.eventlog
                capabilities=1
                if test "$TVP_GHC_SMP" = YES; then capabilities=2; fi
                test "$(../eventlog-reader/inspect-eventlog consumer.eventlog "$capabilities")" = ghc-eventlog-ok
                ;;
            esac
          )
        done
        for selectorMode in parallel profiled; do
          mkdir "selector-$selectorMode"
          (
            cd "selector-$selectorMode"
            cp ${../6.10.4/SelectorGC.hs} Main.hs
            flags=()
            rts=(-N2)
            if test "$selectorMode" = profiled; then flags=(-prof -auto-all); rts=(-N1 -p); fi
            ${ghc} +RTS -K50M -RTS --make -O -threaded -debug "''${flags[@]}" \
              -package base-4.2.0.2 Main.hs -o selector-gc >&2
            test "$(./selector-gc +RTS "''${rts[@]}" -RTS)" = ghc-selector-gc-ok
          )
        done
        mkdir base3 haskell98 helpers package-db
        (
          cd base3
          cp ${../6.10.4/Base3.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-3.0.3.2 Main.hs -o base3 >&2
          test "$(./base3)" = ghc-base3-ok
        )
        (
          cd haskell98
          cp ${../6.10.4/Haskell98.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.2.0.2 -package haskell98 Main.hs -o haskell98 >&2
          test "$(./haskell98)" = ghc-haskell98-ok
        )
        (
          cd helpers
          cp ${../6.10.4/Helpers.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.2.0.2 \
            -package utf8-string -package terminfo -package haskeline Main.hs -o helpers >&2
          printf '%s\n' native-42 | ./helpers > helpers.stdout
          test "$(cat helpers.stdout)" = ghc-helpers-ok
        )
        (
          cd package-db
          cp ${./PackageDb.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.2.0.2 \
            -package Cabal -package ghc-binary -package bin-package-db Main.hs -o package-db >&2
          test "$(./package-db)" = ghc-package-db-ok
        )
        for backend in seq par; do
          mkdir "dph-$backend"
          (
            cd "dph-$backend"
            cp ${../6.10.4/DataParallel.hs} Main.hs
            cp ${../6.10.4/Vectorised.hs} Vectorised.hs
            ${ghc} +RTS -K50M -RTS --make -O -threaded "-fdph-$backend" \
              -hide-all-packages -package base-4.2.0.2 "-package" "dph-$backend" \
              "-package" "dph-prim-$backend" Main.hs -o data-parallel >&2
            test "$(./data-parallel +RTS -N2 -RTS)" = ghc-dph-ok
          )
        done
        printf '%s\n' ghc-consumers-ok
      '';
      expected = "ghc-consumers-ok";
    };
    tooling = {
      tools = [ tools.grep ];
      script = environment + ''
        mkdir hsc2hs api via-c native callback debugger template-haskell coverage documentation cabal-script
        (
          cd cabal-script
          cp ${./CabalScript.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -package base-4.2.0.2 -package Cabal Main.hs -o generator >&2
          mkdir "work ' directory"
          ./generator ${spec.runtime.shell}/bin/bash "$PWD/work ' directory"
          test "$(head -n1 cabal-generated.sh)" = '#!${spec.runtime.shell}/bin/bash'
          chmod +x cabal-generated.sh
          test "$(PATH=/no-tools ./cabal-generated.sh)" = ghc-cabal-script-ok
        )
        (
          cd hsc2hs
          cp ${../Constants.hsc} Constants.hsc
          cp ${../ConstantsMain.hs} Main.hs
          ${package}/${layout.hsc2hs} -v Constants.hsc >&2
          ${ghc} +RTS -K50M -RTS --make -O -package base-4.2.0.2 Main.hs -o constants >&2
          test "$(./constants)" = ghc-hsc2hs-ok
        )
        (
          cd api
          cp ${../6.10.4/CompilerApi.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make ${if features.compilerProfiling then "-prof -auto-all" else ""} \
            -package base-4.2.0.2 -package ghc Main.hs -o api >&2
          test "$(./api '${package}/${layout.topDirectory}')" = ghc-api-ok
        )
        for backend in via-c native; do
          (
            cd "$backend"
            cp ${../Backend.hs} Main.hs
            flags=(-fasm)
            if test "$backend" = via-c; then flags=(-fvia-C); fi
            ${ghc} +RTS -K50M -RTS --make -v -O2 -split-objs "''${flags[@]}" \
              -package base-4.2.0.2 Main.hs -o answer > build.stdout 2> build.stderr || { cat build.stderr >&2; exit 1; }
            cat build.stderr >&2
            ${tools.grep}/bin/grep -F '/ghc-split' build.stderr >&2
            if test "$backend" = via-c; then ${tools.grep}/bin/grep -F '/ghc-asm' build.stderr >&2; fi
            test "$(./answer)" = 42
          )
        done
        (
          cd callback
          cp ${../6.10.4/Callback.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -O -package base-4.2.0.2 Main.hs -o callback >&2
          test "$(./callback)" = ghc-callback-ok
        )
        ${
          if features.bfdDebugging then
            ''
              mkdir debug-symbols
              (
                cd debug-symbols
                cp ${./DebugSymbols.hs} Main.hs
                ${ghc} +RTS -K50M -RTS --make -debug -package base-4.2.0.2 Main.hs -o debug-symbols >&2
                test "$(./debug-symbols ./debug-symbols)" = ghc-debug-symbols-ok
              )
            ''
          else
            ""
        }
        ${
          if features.ghci then
            ''
              test "$(${ghc} -v0 -ignore-dot-ghci -e 'putStrLn "ghc-interpreter-ok"')" = ghc-interpreter-ok
              (
                cd debugger
                cp ${../6.10.4/Debuggee.hs} Debuggee.hs
                printf '%s\n' ':break twice' ':main' ':continue' ':quit' > commands.ghci
                ${ghc} --interactive -v0 -ignore-dot-ghci Debuggee.hs < commands.ghci > debugger.stdout 2> debugger.stderr
                cat debugger.stderr >&2
                ${tools.grep}/bin/grep -E 'Breakpoint [0-9]+ activated at' debugger.stdout >&2
                ${tools.grep}/bin/grep -F 'Stopped at' debugger.stdout >&2
                ${tools.grep}/bin/grep -x 42 debugger.stdout >&2
              )
            ''
          else
            ""
        }
        ${
          if features.templateHaskell then
            ''
              (
                cd template-haskell
                cp ${../TemplateHaskell.hs} Main.hs
                ${ghc} +RTS -K50M -RTS --make -XTemplateHaskell \
                  -package base-4.2.0.2 -package template-haskell Main.hs -o th >&2
                test "$(./th)" = 42
              )
            ''
          else
            ""
        }
        (
          cd coverage
          cp ${../6.10.4/Covered.hs} Main.hs
          ${ghc} +RTS -K50M -RTS --make -fhpc -hpcdir .hpc -package base-4.2.0.2 Main.hs -o covered >&2
          test "$(./covered)" = 42
          test -s covered.tix
          test "$(${package}/${layout.hpc} version)" = 'hpc tools, version 0.6'
          ${package}/${layout.hpc} report covered --hpcdir=.hpc > coverage.txt
          ${tools.grep}/bin/grep -E '[1-9][0-9]*%[[:space:]]+expressions used' coverage.txt >&2
        )
        (
          cd documentation
          cp ${./Documented.hs} Documented.hs
          ${package}/${layout.haddock} --version > version.txt
          ${tools.grep}/bin/grep -F 'Haddock version 2.6.1' version.txt >&2
          mkdir html
          ${package}/${layout.haddock} --html -o html Documented.hs >&2
          test -s html/Documented.html
          test -s html/haddock.css
          ${tools.grep}/bin/grep -F 'A documented answer' html/Documented.html >&2
          ${tools.grep}/bin/grep -F 'ID="i:DocumentedClass"' html/Documented.html >&2
          ${tools.grep}/bin/grep -F 'ID="i:DocumentedValue"' html/Documented.html >&2
          ${tools.grep}/bin/grep -F 'NAME="v:isJust"' html/Documented.html >&2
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
