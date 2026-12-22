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
  integerPackageId =
    if integerLibrary == "integer-simple" then "integer-simple-0.1.1.1" else "integer-gmp-1.0.2.0";
  environment = ''
    export LC_ALL=C LANG=C TZ=UTC0 TERM=dumb
    export TERMINFO=${spec.ncurses}/share/terminfo TERMINFO_DIRS=${spec.ncurses}/share/terminfo
    export HOME="$PWD/home"
    mkdir -p "$HOME"
    unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
    bounded() { ${tools.coreutils}/bin/timeout --kill-after=5s 120s "$@"; }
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
      ];
      script = environment + ''
        test "$(${ghc} --numeric-version)" = 8.8.4
        test "$(bounded ${tools.coreutils}/bin/env GHCRTS=-K50M ${ghc} --numeric-version)" = 8.8.4
        test "$(${ghcPkg} --version)" = 'GHC package manager version 8.8.4'
        test -x ${package}/${layout.nativeExecutable}
        test -x ${package}/${layout.nativePackageManager}
        test -x ${package}/bin/runghc
        top="$(${tools.coreutils}/bin/readlink -f -- "$(${ghc} --print-libdir)")"
        test "$top" = '${package}/${layout.topDirectory}'
        # The installed target setting must agree with the selected backend
        # profile; Make-only registration choices leave configure's default.
        ${tools.grep}/bin/grep -F '("Unregisterised", "${
          if features.registered then "NO" else "YES"
        }")' "$top/settings" >&2
        # Imported profiling records need their real ELF object sizes: a
        # zero-size copy relocation aliases distinct cost centres at exit.
        ${tools.binutils}/bin/readelf --dyn-syms --wide \
          "$top/ghc-8.8.4/libHSghc-8.8.4_p-ghc8.8.4.so" > profiled-ghc-symbols.txt
        costCentres=0
        while read -r number value size type binding visibility index name rest; do
          case "$name" in
            *_cc)
              if test "$type" = OBJECT && test "$index" != UND; then
                test "$size" -gt 0
                costCentres=$((costCentres + 1))
              fi
              ;;
          esac
        done < profiled-ghc-symbols.txt
        test "$costCentres" -gt 0
        # A static iserv can load libraries that refer to its RTS. Its
        # dynamic ELF table must export those definitions as well as
        # containing them in its private symbol table.
        for helper in '${package}/${layout.externalInterpreter}' '${package}/${layout.externalInterpreterProfiling}'; do
          ${tools.binutils}/bin/nm -D --defined-only "$helper" > interpreter-symbols.txt
          ${tools.grep}/bin/grep -E '[[:space:]]stg_thawArrayzh$' interpreter-symbols.txt >&2
        done
        # Combined interpretation must share the same profiled base/RTS DSOs
        # as its helper; a static helper can expose a different stdout CAF.
        ${tools.binutils}/bin/readelf -d '${package}/${layout.externalInterpreterProfilingDynamic}' > profiled-dynamic-helper-needed.txt
        ${tools.grep}/bin/grep -E 'NEEDED.*libHSbase-4[.]13[.]0[.]0_p-ghc8[.]8[.]4[.]so' profiled-dynamic-helper-needed.txt >&2
        ${tools.grep}/bin/grep -E 'NEEDED.*libHSrts_thr_p-ghc8[.]8[.]4[.]so' profiled-dynamic-helper-needed.txt >&2
        test -d '${package}/${layout.packageDatabase}'
        test -s '${package}/${layout.packageDatabase}/package.cache'
        test -f '${package}/${layout.packageDatabase}/package.cache.lock'
        test ! -s '${package}/${layout.packageDatabase}/package.cache.lock'
        test ! -e '${package.artifact}/${layout.packageDatabase}/package.cache'
        test -f '${package.artifact}/${layout.packageDatabase}/package.cache.lock'
        test ! -s '${package.artifact}/${layout.packageDatabase}/package.cache.lock'
        for packageId in \
          ghc-8.8.4 rts-1.0 ghc-prim-0.5.3 ${integerPackageId} \
          base-4.13.0.0 deepseq-1.4.4.0 \
          array-0.5.4.0 containers-0.6.2.1 bytestring-0.10.10.1 \
          directory-1.3.6.0 process-1.6.9.0 filepath-1.4.2.1 pretty-1.1.3.6 \
          unix-2.7.2.2 template-haskell-2.15.0.0 Cabal-3.0.1.0 hpc-0.6.0.3 \
          binary-0.8.7.0 ghc-boot-8.8.4 ghc-boot-th-8.8.4 ghci-8.8.4 \
          transformers-0.5.6.2 terminfo-0.4.1.4 haskeline-0.7.5.0 \
          time-1.9.3 xhtml-3000.2.2.1 stm-2.5.0.0 parallel-3.2.2.0 \
          mtl-2.2.2 parsec-3.1.14.0 text-1.2.4.0 \
          ghc-compact-0.1.0.0 ghc-heap-8.8.4 libiserv-8.8.4; do
          ${ghcPkg} --simple-output list "$packageId" > package-version.txt
          ${tools.grep}/bin/grep -E "(^| )$packageId( |$)" package-version.txt >&2
        done
        ${ghcPkg} --simple-output list '${
          if integerLibrary == "integer-simple" then "integer-gmp" else "integer-simple"
        }' > other-integer.txt
        test ! -s other-integer.txt || test -z "$(cat other-integer.txt)"
        ${ghcPkg} field binary exposed > binary-exposed.txt
        ${tools.grep}/bin/grep -E '^exposed: True$' binary-exposed.txt >&2
        ${ghc} --info > compiler-info.txt
        ${tools.grep}/bin/grep -F '("RTS expects libdw","${
          if features.dwarfUnwinding then "YES" else "NO"
        }")' compiler-info.txt >&2
        ${ghcPkg} field terminfo extra-libraries > terminal-libraries.txt
        ${tools.grep}/bin/grep -w '${features.terminalLibrary}' terminal-libraries.txt >&2
        ${ghcPkg} field terminfo library-dirs > terminal-dirs.txt
        ${tools.grep}/bin/grep -F '${spec.ncurses}/lib' terminal-dirs.txt >&2
        ${ghcPkg} field terminfo ld-options > terminal-ld-options.txt
        ${tools.grep}/bin/grep -F -- '-Wl,-rpath,${spec.ncurses}/lib' terminal-ld-options.txt >&2
        # Bundled libffi is a transitive ELF dependency of the shared RTS.
        # GNU ld's explicit-sysroot lookup needs its owned package directory.
        rtsDirectory='${package}/${layout.rtsDirectory}'
        test -s "$rtsDirectory/libffi.so.7"
        ${tools.binutils}/bin/readelf -d "$rtsDirectory/libHSrts-ghc8.8.4.so" > rts-shared-needed.txt
        ${tools.grep}/bin/grep -E 'NEEDED.*libffi[.]so[.]7' rts-shared-needed.txt >&2
        ${
          if features.numa then
            ''
              ${ghcPkg} field rts extra-libraries > rts-numa-libraries.txt
              ${tools.grep}/bin/grep -w numa rts-numa-libraries.txt >&2
              ${ghcPkg} field rts library-dirs > rts-numa-dirs.txt
              ${tools.grep}/bin/grep -F '${spec.numactl}/lib' rts-numa-dirs.txt >&2
              ${tools.binutils}/bin/readelf -d "$rtsDirectory/libHSrts_thr-ghc8.8.4.so" > rts-numa-needed.txt
              ${tools.grep}/bin/grep -E 'NEEDED.*libnuma[.]so[.]1' rts-numa-needed.txt >&2
            ''
          else
            ""
        }
        ${ghcPkg} field rts ld-options > rts-ld-options.txt
        ${tools.grep}/bin/grep -F -- "-Wl,-rpath-link,$rtsDirectory" rts-ld-options.txt >&2
        # This procedure's declared glibc provides these APIs in libc. Stale
        # compatibility-library names make GHCi/TH search for absent rt/dl DSOs.
        ${ghcPkg} field unix extra-libraries > unix-libraries.txt
        if ${tools.grep}/bin/grep -E '(^|[[:space:]])(rt|dl)([[:space:]]|$)' unix-libraries.txt; then
          printf '%s\n' 'Unix metadata requests obsolete rt/dl compatibility libraries.' >&2
          exit 1
        fi
        ${ghcPkg} field '${integerLibrary}' extra-libraries > integer-libraries.txt
        ${
          if integerLibrary == "integer-gmp" then
            ''
              ${tools.grep}/bin/grep -w gmp integer-libraries.txt >&2
              ${ghcPkg} field integer-gmp library-dirs > integer-dirs.txt
              ${tools.grep}/bin/grep -F '${spec.gmp}/lib' integer-dirs.txt >&2
            ''
          else
            ''
              if ${tools.grep}/bin/grep -w gmp integer-libraries.txt; then exit 1; fi
            ''
        }
        for way in ${builtins.concatStringsSep " " features.runtimeWays}; do
          case "$way" in
            v) suffix=.a ;;
            dyn) suffix=-ghc8.8.4.so ;;
            *_dyn) suffix="_''${way%_dyn}-ghc8.8.4.so" ;;
            *) suffix="_$way.a" ;;
          esac
          rtsLibrary="$rtsDirectory/libHSrts$suffix"
          test -s "$rtsLibrary" || {
            printf 'ghc: missing installed RTS way %s at %s\n' "$way" "$rtsLibrary" >&2
            exit 1
          }
        done
        find "$top" -type f > installed-files.txt
        for way in ${builtins.concatStringsSep " " features.libraryWays}; do
          case "$way" in
            v) suffix='[.]a'; interfaceSuffix=hi ;;
            dyn) suffix='-ghc8[.]8[.]4[.]so'; interfaceSuffix=dyn_hi ;;
            *_dyn) suffix="_''${way%_dyn}-ghc8[.]8[.]4[.]so"; interfaceSuffix="$way"_hi ;;
            *) suffix="_$way[.]a"; interfaceSuffix="$way"_hi ;;
          esac
          for packageId in base-4.13.0.0 ${integerPackageId} ghc-8.8.4; do
            ${tools.grep}/bin/grep -E "/libHS$packageId$suffix$" installed-files.txt >&2
          done
          # Cabal's original installer knew only the single profiling and
          # dynamic ways; require p_dyn interfaces as well as the actual DSOs.
          for modulePath in base-4.13.0.0/Prelude ${integerPackageId}/GHC/Integer ghc-8.8.4/GHC; do
            interface=$(find "$top" -path "*/$modulePath.$interfaceSuffix" -print -quit)
            test -s "$interface"
          done
        done
        prelude=$(find "$top" -path '*/base-4.13.0.0/Prelude.hi' -print -quit)
        test -s "$prelude"
        ${ghc} --show-iface "$prelude" > prelude.iface
        ${tools.grep}/bin/grep -F Prelude prelude.iface >&2
        test -s "$top/template-hsc.h"
        for helper in '${package}/${layout.externalInterpreter}' \
          '${package}/${layout.externalInterpreterProfiling}' \
          '${package}/${layout.externalInterpreterDynamic}' \
          '${package}/${layout.externalInterpreterProfilingDynamic}'; do
          test -x "$helper"
        done
        ${
          if features.compilerDynamic then
            ''
              ${tools.binutils}/bin/readelf -d ${package}/${layout.nativeExecutable} > compiler-dynamic.txt
              ${tools.grep}/bin/grep -E 'NEEDED.*libHSghc-8[.]8[.]4${
                if features.compilerProfiling then "_p" else ""
              }-ghc8[.]8[.]4[.]so' compiler-dynamic.txt >&2
              ${tools.grep}/bin/grep -F '${package}/' compiler-dynamic.txt >&2
            ''
          else
            ""
        }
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
        # Four Happy1.19.12 and four Alex3.2.5 source products, including
        # Cabal's field lexer. All eight come from this release's source;
        # only blank lines and source-location directives are normalized.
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
        test "$count" = 8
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
          bounded ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.13.0.0 \
            -package bytestring -package binary Main.hs -o inspect-eventlog >&2
        )
        for mode in vanilla profiling debug debug-profiling ticky dynamic profiling-dynamic debug-dynamic eventlog dynamic-eventlog \
          threaded threaded-debug threaded-profiling threaded-debug-profiling threaded-dynamic \
          threaded-profiling-dynamic threaded-debug-dynamic threaded-eventlog threaded-dynamic-eventlog; do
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
              profiling-dynamic) flags=(-prof -dynamic -auto-all); rts=(-p) ;;
              threaded-profiling-dynamic) flags=(-threaded -prof -dynamic -auto-all); rts=(-p) ;;
              debug-dynamic) flags=(-debug -dynamic) ;;
              threaded-debug-dynamic) flags=(-threaded -debug -dynamic) ;;
              # Scheduling events are explicitly requested through -ls.
              eventlog) flags=(-eventlog); rts=(-ls) ;;
              threaded-eventlog) flags=(-threaded -eventlog); rts=(-ls) ;;
              dynamic-eventlog) flags=(-dynamic -eventlog); rts=(-ls) ;;
              threaded-dynamic-eventlog) flags=(-threaded -dynamic -eventlog); rts=(-ls) ;;
            esac
            printf 'ghc: installed %s/%s consumer %s\n' '${features.profile}' '${integerLibrary}' "$mode" >&2
            bounded ${ghc} +RTS -K50M -RTS --make -O -rtsopts "''${flags[@]}" \
              -hide-all-packages -package base-4.13.0.0 -package array -package bytestring \
              -package parallel -package stm -package mtl -package parsec -package text \
              -package containers -package deepseq -package filepath -package directory \
              -package process -package pretty \
              -package unix -package transformers \
              -package Cabal -package time -package xhtml Main.hs -o consumer >&2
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
              threaded*)
                ${
                  if features.smp then
                    ''
                      run_consumer "''${rts[@]}" -N1
                      export TVP_GHC_SMP=YES
                      rts+=(-N2)
                    ''
                  else
                    ''
                      # NOSMP retains threaded RTS ways, but RtsFlags.c
                      # excludes the entire -N option, including -N1.
                      test "$TVP_GHC_SMP" = NO
                    ''
                }
                ;;
            esac
            run_consumer "''${rts[@]}"
            ${
              if features.numa then
                ''
                  if test "$mode" = threaded; then
                    # Node zero exists on ordinary Linux NUMA and UMA workers;
                    # this runs the declared libnuma integration itself.
                    run_consumer "''${rts[@]}" --numa=1
                  fi
                ''
              else
                ""
            }
            case "$mode" in
              *profiling*)
                test -s consumer.prof
                ${tools.grep}/bin/grep -F 'COST CENTRE' consumer.prof >&2
                ;;
              ticky)
                test -s consumer.ticky
                ${tools.grep}/bin/grep -E 'ENTERS: [1-9][0-9]*' consumer.ticky >&2
                ;;
            esac
            case "$mode" in
              *dynamic*)
                ${tools.binutils}/bin/readelf -d consumer > dynamic.txt
                profileSuffix=
                case "$mode" in *profiling*) profileSuffix=_p ;; esac
                ${tools.grep}/bin/grep -E "NEEDED.*libHSbase-4[.]13[.]0[.]0$profileSuffix-ghc8[.]8[.]4[.]so" dynamic.txt >&2
                ${tools.grep}/bin/grep -F '${package}/' dynamic.txt >&2
                ;;
            esac
            case "$mode" in
              *eventlog)
                test -s consumer.eventlog
                capabilities=1
                if test "$TVP_GHC_SMP" = YES; then capabilities=2; fi
                test "$(bounded ../eventlog-reader/inspect-eventlog consumer.eventlog "$capabilities")" = ghc-eventlog-ok
                ;;
            esac
          )
        done
        ${
          if features.smp then
            ''
              for selectorMode in parallel profiled; do
                mkdir "selector-$selectorMode"
                (
                  cd "selector-$selectorMode"
                  cp ${./SelectorGC.hs} Main.hs
                  flags=()
                  rts=(-N2)
                  if test "$selectorMode" = profiled; then flags=(-prof -auto-all); rts=(-N2 -p); fi
                  bounded ${ghc} +RTS -K50M -RTS --make -O -rtsopts -threaded -debug "''${flags[@]}" \
                    -package base-4.13.0.0 Main.hs -o selector-gc >&2
                  test "$(bounded ./selector-gc +RTS "''${rts[@]}" -RTS)" = ghc-selector-gc-ok
                )
              done
            ''
          else
            ""
        }
        # Upstream #15723: an inlined external SCC needs an indirect data
        # reference, while a local SCC retains direct addressing. Keep the
        # real profiled shared link as well as the NCG relocation assertions.
        mkdir cost-centre-pic
        (
          cd cost-centre-pic
          cp ${./T15723A.hs} T15723A.hs
          cp ${./T15723B.hs} T15723B.hs
          for module in T15723A T15723B; do
            bounded ${ghc} +RTS -K50M -RTS -hide-all-packages -package base-4.13.0.0 \
              -prof -dynamic -fPIC -fforce-recomp -O2 -c "$module.hs" -o "$module.o" >&2
          done
          ${tools.binutils}/bin/objdump -r T15723B.o > relocations.txt
          ${
            if features.nativeCodeGenerator then
              ''
                ${tools.grep}/bin/grep -E 'R_X86_64_[A-Z0-9_]*GOTPCREL[A-Z0-9_]*[[:space:]]+T15723A_foo1_.*_cc' relocations.txt >&2
                ${tools.grep}/bin/grep -E 'R_X86_64_PC32[[:space:]]+T15723B_test1_.*_cc' relocations.txt >&2
              ''
            else
              ""
          }
          bounded ${ghc} +RTS -K50M -RTS -prof -dynamic -shared T15723B.o -o T15723B.so >&2
          test -s T15723B.so
          ${tools.binutils}/bin/readelf -h T15723B.so > shared-header.txt
          ${tools.grep}/bin/grep -E 'Type:[[:space:]]+DYN' shared-header.txt >&2
          printf '%s\n' ghc-cost-centre-pic-ok >&2
        )
        mkdir helpers package-db core-libraries
        (
          cd helpers
          cp ${./Helpers.hs} Main.hs
          bounded ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.13.0.0 \
            -package terminfo -package haskeline Main.hs -o helpers >&2
          printf '%s\n' native-42 | bounded ./helpers > helpers.stdout
          test "$(cat helpers.stdout)" = ghc-helpers-ok
        )
        # These public libraries are new to this source era. Check their
        # real heap/compact APIs under every installed library ABI.
        for libraryWay in vanilla profiling dynamic profiling-dynamic; do
          mkdir "core-libraries/$libraryWay"
          (
            cd "core-libraries/$libraryWay"
            cp ${./CoreLibraries.hs} Main.hs
            flags=()
            case "$libraryWay" in
              profiling) flags=(-prof) ;;
              dynamic) flags=(-dynamic) ;;
              profiling-dynamic) flags=(-prof -dynamic) ;;
            esac
            bounded ${ghc} +RTS -K50M -RTS --make -O0 "''${flags[@]}" \
              -hide-all-packages -package base-4.13.0.0 \
              -package ghc-compact -package ghc-heap Main.hs -o core-libraries >&2
            test "$(bounded ./core-libraries)" = ghc-core-libraries-ok
          )
        done
        (
          cd package-db
          cp ${./PackageDb.hs} Main.hs
          bounded ${ghc} +RTS -K50M -RTS --make -hide-all-packages -package base-4.13.0.0 \
            -package ghc-boot -package binary -package bytestring Main.hs -o package-db >&2
          test "$(bounded ./package-db)" = ghc-package-db-ok
        )
        printf '%s\n' ghc-consumers-ok
      '';
      expected = "ghc-consumers-ok";
    };
    tooling = {
      tools = [
        tools.grep
        tools.findutils
        tools.binutils
      ];
      script = environment + ''
        mkdir hsc2hs api backend llvm callback debugger template-haskell coverage documentation cabal-script
        mkdir foreign-call-stack-map
        (
          cd foreign-call-stack-map
          cp ${./ForeignCallStackMap.hs} Main.hs
          cp ${./ForeignCallStackMap.cmm} StackMap.cmm
          cp ${./ForeignCallStackMap.c} NextNode.c
          bounded ${ghc} +RTS -K50M -RTS --make -O2 \
            -hide-all-packages -package base-4.13.0.0 -package ghc-prim \
            Main.hs StackMap.cmm NextNode.c -o stack-map >&2
          bounded ./stack-map > stack-map.stdout
          test "$(cat stack-map.stdout)" = ghc-foreign-call-stack-map-ok
          printf '%s\n' ghc-foreign-call-stack-map-ok >&2
        )
        # GHC #19237: safe-call suspension releases the capability, so
        # virtual-register arguments must be evaluated before that point.
        # Keep the optimized program and a competing Haskell thread; NOSMP
        # unregisterised RTS ways have one capability and reject all -N flags.
        mkdir safe-foreign-call
        (
          cd safe-foreign-call
          cp ${./SafeForeignCall.hs} Main.hs
          cp ${./SafeForeignCall.c} SafeForeignCall.c
          bounded ${ghc} +RTS -K50M -RTS --make -O2 -threaded -rtsopts \
            -hide-all-packages -package base-4.13.0.0 \
            Main.hs SafeForeignCall.c -o safe-foreign-call >&2
          bounded ./safe-foreign-call ${if features.smp then "+RTS -N2 -RTS" else ""} > safe-ffi.stdout || {
            status=$?
            cat safe-ffi.stdout >&2
            printf 'Safe foreign-call regression exited with status %s\n' "$status" >&2
            exit "$status"
          }
          test "$(cat safe-ffi.stdout)" = ghc-safe-foreign-call-ok
          printf '%s\n' ghc-safe-foreign-call-ok >&2
        )
        # Exercise the installed heap-profile wrapper, including its relocated
        # executable directory, rather than calling the internal ELF directly.
        mkdir heap-postscript
        (
          cd heap-postscript
          cp ${./HeapProfile.hp} profile.hp
          bounded ${package}/bin/hp2ps profile.hp >&2
          test -s profile.ps
          ${tools.grep}/bin/grep -F -x '%!PS-Adobe-2.0' profile.ps >&2
          ${tools.grep}/bin/grep -F -x '%%Title: TVP heap profile' profile.ps >&2
          ${tools.grep}/bin/grep -F '%%Creator: hp2ps (version ' profile.ps >&2
          ${tools.grep}/bin/grep -F -x showpage profile.ps >&2
          printf '%s\n' ghc-heap-postscript-ok >&2
        )
        # Native foreign-C preprocessing must retain #16737's forwarded
        # macros/headers while exposing their ordinary driver spellings to
        # the active hardening policy. Unknown forwarding stays rejected.
        mkdir foreign-preprocessor
        (
          cd foreign-preprocessor
          cp ${./ForeignPreprocess.c} ForeignPreprocess.c
          cp ${./ForeignPreprocess.hs} Main.hs
          mkdir "joined headers" "paired headers"
          cp ${./ForeignPreprocessJoined.h} "joined headers/ForeignPreprocessJoined.h"
          cp ${./ForeignPreprocessPaired.h} "paired headers/ForeignPreprocessPaired.h"
          cp ${./ForeignPreprocessForced.h} "forced header.h"
          bounded ${ghc} +RTS -K50M -RTS -c ForeignPreprocess.c -o foreign.o \
            -optP-DTVP_JOINED=20 -optP-D -optPTVP_PAIRED=22 \
            -optP-DTVP_REMOVED_JOINED=1 -optP-UTVP_REMOVED_JOINED \
            -optP-D -optPTVP_REMOVED_PAIRED=1 -optP-U -optPTVP_REMOVED_PAIRED \
            -optP-DTVP_ORDER=7 -optP-UTVP_ORDER -optP-DTVP_ORDER=42 \
            -optP-I"$PWD/joined headers" -optP-I -optP"$PWD/paired headers" \
            -optP-include -optP"$PWD/forced header.h" >&2
          bounded ${ghc} +RTS -K50M -RTS --make -hide-all-packages \
            -package base-4.13.0.0 Main.hs foreign.o -o foreign-consumer >&2
          test "$(bounded ./foreign-consumer)" = ghc-foreign-preprocessor-ok
          if bounded ${ghc} +RTS -K50M -RTS -c ForeignPreprocess.c \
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
        # A legal SOURCE-imported orphan cycle must preserve its instance
        # while excluding itself from its interface dependency metadata (#14128).
        mkdir orphan-cycle
        (
          cd orphan-cycle
          cp ${../fixtures/orphan-cycle}/*.hs ${../fixtures/orphan-cycle}/*.hs-boot .
          bounded ${ghc} +RTS -K50M -RTS --make -fforce-recomp -O0 \
            -hide-all-packages -package base-4.13.0.0 Main.hs -o orphan-cycle >&2
          test "$(bounded ./orphan-cycle)" = ghc-orphan-cycle-ok
          for module in OrphanInstance OrphanBridge; do
            bounded ${ghc} --show-iface "$module.hi" > "$module.iface"
            section=0
            orphan=0
            while read -r line; do
              case "$line" in
                orphans:*) section=1 ;;
                'family instance modules:'*)
                  test "$section" = 1
                  section=2
                  break
                  ;;
              esac
              if test "$section" = 1; then
                case "$line" in *OrphanInstance*) orphan=1 ;; esac
              fi
            done < "$module.iface"
            test "$section" = 2
            case "$module" in
              OrphanInstance) test "$orphan" = 0 ;;
              OrphanBridge) test "$orphan" = 1 ;;
            esac
          done
          printf '%s\n' ghc-orphan-cycle-ok >&2
        )
        (
          cd cabal-script
          cp ${./CabalScript.hs} Main.hs
          bounded ${ghc} +RTS -K50M -RTS --make -package base-4.13.0.0 -package Cabal Main.hs -o generator >&2
          mkdir "work ' directory"
          bounded ./generator ${spec.runtime.shell}/bin/bash "$PWD/work ' directory"
          test "$(head -n1 cabal-generated.sh)" = '#!${spec.runtime.shell}/bin/bash'
          chmod +x cabal-generated.sh
          test "$(PATH=/no-tools bounded ./cabal-generated.sh)" = ghc-cabal-script-ok
        )
        (
          cd hsc2hs
          cp ${./Constants.hsc} Constants.hsc
          cp ${./ConstantsMain.hs} Main.hs
          bounded ${package}/${layout.hsc2hs} -v Constants.hsc >&2
          bounded ${ghc} +RTS -K50M -RTS --make -O -package base-4.13.0.0 Main.hs -o constants >&2
          test "$(bounded ./constants)" = ghc-hsc2hs-ok
        )
        mkdir tags
        (
          cd tags
          printf '%s\n' 'module Tags where' 'answer :: Int' 'answer = 42' > Tags.hs
          bounded ${package}/${layout.ghctags} --topdir '${package}/${layout.topDirectory}' \
            --both Tags.hs > ghctags.stdout 2> ghctags.stderr || { cat ghctags.stderr >&2; exit 1; }
          cat ghctags.stdout ghctags.stderr >&2
          test -s tags
          test -s TAGS
          ${tools.grep}/bin/grep -F -x "$(printf 'answer\tTags.hs\t3')" tags >&2
          ${tools.grep}/bin/grep -F -x "$(printf 'Tags.answer\tTags.hs\t3')" tags >&2
          ${tools.grep}/bin/grep -a -F 'Tags.answer' TAGS >&2
          # The installed wrapper must discover its own compiler directory.
          # Retain the explicit --topdir check above as a separate interface.
          mkdir automatic-topdir
          (
            cd automatic-topdir
            bounded ${package}/${layout.ghctags} --both ../Tags.hs > ghctags.stdout 2> ghctags.stderr || { cat ghctags.stderr >&2; exit 1; }
            test -s tags
            test -s TAGS
            ${tools.grep}/bin/grep -a -F 'Tags.answer' TAGS >&2
          )
        )
        (
          cd api
          cp ${./CompilerApi.hs} Main.hs
          bounded ${ghc} +RTS -K50M -RTS --make ${
            if features.compilerProfiling then "-prof -auto-all" else ""
          } ${if features.compilerDynamic then "-dynamic" else ""} \
            -package base-4.13.0.0 -package ghc Main.hs -o api >&2
          test "$(bounded ./api '${package}/${layout.topDirectory}')" = ghc-api-ok
        )
        (
          cd backend
          cp ${./Backend.hs} Main.hs
          bounded ${ghc} +RTS -K50M -RTS --make -v -O2 ${
            if features.splitObjects then
              "-split-objs"
            else if features.splitSections then
              "-split-sections"
            else
              ""
          } \
            ${if features.nativeCodeGenerator then "-fasm" else "-keep-hc-files"} \
            -package base-4.13.0.0 Main.hs -o answer > build.stdout 2> build.stderr || { cat build.stderr >&2; exit 1; }
          cat build.stderr >&2
          ${
            if features.splitObjects then
              ''
                ${tools.grep}/bin/grep -F '/ghc-split' build.stderr >&2
                test -n "$(find . -type d -name '*_split' -print -quit)"
              ''
            else if features.splitSections && features.nativeCodeGenerator then
              ''
                # Preserve the emitted object before the final link merges
                # its per-function sections; this is the GNU-ld source default.
                ${tools.binutils}/bin/readelf --sections --wide Main.o > sections.txt
                ${tools.grep}/bin/grep -E '[.]text[.]' sections.txt >&2
              ''
            else
              ""
          }
          ${
            if !features.nativeCodeGenerator then
              ''
                test -s Main.hc
                ${tools.grep}/bin/grep -F 'Stg' Main.hc >&2
              ''
            else
              ""
          }
          test "$(bounded ./answer)" = 42
        )
        ${
          if features.llvmBackend then
            ''
              (
                cd llvm
                cp ${./Backend.hs} Main.hs
                test -x ${spec.llvm}/bin/opt
                test -x ${spec.llvm}/bin/llc
                bounded ${spec.llvm}/bin/opt --version > llvm-version.txt
                ${tools.grep}/bin/grep -F 'LLVM version 7.1.0' llvm-version.txt >&2
                # Compile an actual Haskell module through LLVM7.1.0's optimizer
                # and code generator; a version string alone does not qualify it.
                ${tools.coreutils}/bin/timeout --kill-after=5s 300s \
                  ${ghc} +RTS -K50M -RTS --make -v -O2 -fllvm -keep-llvm-files \
                    ${if features.splitSections then "-split-sections" else ""} \
                    -pgmlo ${spec.llvm}/bin/opt -pgmlc ${spec.llvm}/bin/llc \
                    -package base-4.13.0.0 Main.hs -o answer > build.stdout 2> build.stderr || { cat build.stderr >&2; exit 1; }
                cat build.stderr >&2
                ${tools.grep}/bin/grep -F '${spec.llvm}/bin/opt' build.stderr >&2
                ${tools.grep}/bin/grep -F '${spec.llvm}/bin/llc' build.stderr >&2
                test -s Main.ll
                ${tools.grep}/bin/grep -E '^define ' Main.ll >&2
                ${
                  if features.splitSections then
                    ''
                      # LLVM emits Haskell sections for registered targets;
                      # unregisterised targets cannot select LLVM in this era.
                      ${tools.binutils}/bin/readelf --sections --wide Main.o > sections.txt
                      ${tools.grep}/bin/grep -E '[.]text[.]' sections.txt >&2
                    ''
                  else
                    ""
                }
                test "$(bounded ./answer)" = 42
              )
            ''
          else
            ''
              # This source era explicitly rewrites -fllvm to -fvia-C for
              # unregisterised targets; qualify that real fallback behavior.
              (
                cd llvm
                cp ${./Backend.hs} Main.hs
                bounded ${ghc} +RTS -K50M -RTS --make -O2 -fllvm -keep-hc-files \
                  -package base-4.13.0.0 Main.hs -o answer > build.stdout 2> build.stderr || { cat build.stderr >&2; exit 1; }
                cat build.stderr >&2
                ${tools.grep}/bin/grep -F 'Compiler unregisterised, so compiling via C' build.stderr >&2
                test ! -e Main.ll
                test -s Main.hc
                ${tools.grep}/bin/grep -F Stg Main.hc >&2
                test "$(bounded ./answer)" = 42
              )
            ''
        }
        (
          cd callback
          cp ${./Callback.hs} Main.hs
          bounded ${ghc} +RTS -K50M -RTS --make -O -package base-4.13.0.0 Main.hs -o callback >&2
          test "$(bounded ./callback)" = ghc-callback-ok
          # Profiling tags belong to Haskell/RTS libraries, not the bundled
          # C libffi DSO. Separate objects exercise the combined way itself.
          mkdir profiled-dynamic
          (
            cd profiled-dynamic
            cp ${./Callback.hs} Main.hs
            bounded ${ghc} +RTS -K50M -RTS --make -O -prof -dynamic \
              -package base-4.13.0.0 Main.hs -o callback >&2
            test "$(bounded ./callback)" = ghc-callback-ok
            ${tools.binutils}/bin/readelf -d callback > callback-needed.txt
            ${tools.grep}/bin/grep -E 'NEEDED.*libHSbase-4[.]13[.]0[.]0_p-ghc8[.]8[.]4[.]so' callback-needed.txt >&2
            ${tools.grep}/bin/grep -E 'NEEDED.*libHSrts_p-ghc8[.]8[.]4[.]so' callback-needed.txt >&2
            ${tools.binutils}/bin/readelf -d '${package}/${layout.rtsDirectory}/libHSrts_p-ghc8.8.4.so' > rts-needed.txt
            ${tools.grep}/bin/grep -E 'NEEDED.*libffi[.]so[.]7' rts-needed.txt >&2
          )
        )
        ${
          if features.bfdDebugging then
            ''
              mkdir debug-symbols
              (
                cd debug-symbols
                cp ${./DebugSymbols.hs} Main.hs
                bounded ${ghc} +RTS -K50M -RTS --make -debug -package base-4.13.0.0 Main.hs -o debug-symbols >&2
                test "$(bounded ./debug-symbols ./debug-symbols)" = ghc-debug-symbols-ok
              )
            ''
          else
            ""
        }
        # External interpretation is upstream-supported even when the host
        # compiler itself is profiled. Compile a real TH home module and run
        # IO splices through each installed library ABI, including p_dyn.
        for interpreterWay in vanilla profiling dynamic profiling-dynamic; do
          mkdir "template-haskell/$interpreterWay"
          (
            cd "template-haskell/$interpreterWay"
            cp ${./TemplateHaskell.hs} Main.hs
            cp ${./TemplateHaskellProvider.hs} TemplateHaskellProvider.hs
            cp ${./Bytecode.hs} Bytecode.hs
            flags=()
            helper='${package}/${layout.externalInterpreter}'
            case "$interpreterWay" in
              profiling) flags=(-prof); helper='${package}/${layout.externalInterpreterProfiling}' ;;
              dynamic) flags=(-dynamic); helper='${package}/${layout.externalInterpreterDynamic}' ;;
              profiling-dynamic) flags=(-prof -dynamic); helper='${package}/${layout.externalInterpreterProfilingDynamic}' ;;
            esac
            bounded ${ghc} +RTS -K50M -RTS --make -v3 -XTemplateHaskell -fexternal-interpreter \
              "''${flags[@]}" -package base-4.13.0.0 -package template-haskell -package unix \
              Main.hs -o th > th.stdout 2> th.stderr || { cat th.stderr >&2; exit 1; }
            cat th.stderr >&2
            ${tools.grep}/bin/grep -F "Starting $helper" th.stderr >&2
            test "$(bounded ./th)" = 42
            test "$(bounded ${ghc} -v0 -ignore-dot-ghci -fexternal-interpreter "''${flags[@]}" Bytecode.hs -e main)" = 42
          )
        done
        # -i0 requests a heap census at every GC. Require both the source
        # type and constructor selectors, not just valid descriptor pointers.
        for heapWay in profiling profiling-dynamic; do
          mkdir "interpreted-heap-$heapWay"
          (
            cd "interpreted-heap-$heapWay"
            cp ${./InterpretedHeap.hs} InterpretedHeap.hs
            flags=(-prof)
            helper=ghc-iserv-prof
            if test "$heapWay" = profiling-dynamic; then
              flags+=(-dynamic)
              helper=ghc-iserv-prof-dyn
            fi
            test "$(bounded ${ghc} -v0 -ignore-dot-ghci -fexternal-interpreter "''${flags[@]}" \
              -opti+RTS -opti-hy -opti-hyInterpretedPacket -opti-hdInterpretedBox \
              -opti-i0 -opti-RTS InterpretedHeap.hs -e main)" = 42
            test -s "$helper.hp"
            ${tools.grep}/bin/grep -E '^InterpretedPacket[[:space:]]+[1-9][0-9]*$' "$helper.hp" >&2
          )
        done
        cp ${./Backend.hs} RunghcMain.hs
        test "$(bounded ${package}/bin/runghc -f ${ghc} RunghcMain.hs)" = 42
        ${
          if features.compilerProfiling then
            ''
              # Profiled-host support also has to work with the declared
              # default wrapper, without an explicit external-mode flag.
              mkdir default-interpreter
              (
                cd default-interpreter
                cp ${./TemplateHaskell.hs} Main.hs
                cp ${./TemplateHaskellProvider.hs} TemplateHaskellProvider.hs
                bounded ${ghc} +RTS -K50M -RTS --make -v3 -XTemplateHaskell \
                  -package base-4.13.0.0 -package template-haskell -package unix \
                  Main.hs -o th > th.stdout 2> th.stderr || { cat th.stderr >&2; exit 1; }
                cat th.stderr >&2
                ${tools.grep}/bin/grep -F 'Starting ${package}/${layout.externalInterpreter}' th.stderr >&2
                test "$(bounded ./th)" = 42
              )
            ''
          else
            ""
        }
        ${
          if features.debugger then
            ''
              # The 8.8 guide excludes the external debugger. These assertions
              # deliberately exercise the supported internal debugger instead.
              test "$(bounded ${ghc} -v0 -ignore-dot-ghci -fno-external-interpreter -e 'putStrLn "ghc-interpreter-ok"')" = ghc-interpreter-ok
              (
                cd debugger
                cp ${./Debuggee.hs} Debuggee.hs
                printf '%s\n' ':break twice' ':main' ':continue' ':quit' > commands.ghci
                bounded ${ghc} --interactive -v0 -ignore-dot-ghci -fno-external-interpreter Debuggee.hs < commands.ghci > debugger.stdout 2> debugger.stderr
                cat debugger.stderr >&2
                ${tools.grep}/bin/grep -E 'Breakpoint [0-9]+ activated at' debugger.stdout >&2
                ${tools.grep}/bin/grep -F 'Stopped in Debuggee.twice, Debuggee.hs:4:15-27' debugger.stdout >&2
                ${tools.grep}/bin/grep -x 42 debugger.stdout >&2
              )
            ''
          else
            ""
        }
        mkdir external-api
        (
          cd external-api
          cp ${./ExternalApi.hs} Main.hs
          bounded ${ghc} +RTS -K50M -RTS --make ${if features.compilerProfiling then "-prof" else ""} \
            ${if features.compilerDynamic then "-dynamic" else ""} \
            -package base-4.13.0.0 -package ghc Main.hs -o external-api >&2
          test "$(bounded ./external-api '${package}/${layout.topDirectory}')" = ghc-external-api-constraint-ok
        )
        mkdir stacktrace
        (
          cd stacktrace
          cp ${./StackTrace.hs} Main.hs
          bounded ${ghc} +RTS -K50M -RTS --make -g -package base-4.13.0.0 Main.hs -o stacktrace >&2
          test "$(bounded ./stacktrace '${
            if features.dwarfUnwinding then "with-libdw" else "without-libdw"
          }')" = ghc-stacktrace-ok
        )
        (
          cd coverage
          cp ${./Covered.hs} Main.hs
          bounded ${ghc} +RTS -K50M -RTS --make -fhpc -hpcdir .hpc -package base-4.13.0.0 Main.hs -o covered >&2
          test "$(bounded ./covered)" = 42
          test -s covered.tix
          test "$(${package}/${layout.hpc} version)" = 'hpc tools, version 0.67'
          bounded ${package}/${layout.hpc} report covered > coverage.txt
          ${tools.grep}/bin/grep -E '[1-9][0-9]*%[[:space:]]+expressions used' coverage.txt >&2
        )
        (
          cd documentation
          test -s '${package}/${layout.haddockDataDirectory}/html/Ocean.theme/ocean.css'
          cp ${./Documented.hs} Documented.hs
          bounded ${package}/${layout.haddock} --version > version.txt
          ${tools.grep}/bin/grep -F 'Haddock version 2.23.0' version.txt >&2
          baseInterface="$(bounded ${ghcPkg} field --simple-output base-4.13.0.0 haddock-interfaces)"
          baseHtml="$(bounded ${ghcPkg} field --simple-output base-4.13.0.0 haddock-html)"
          test -s "$baseInterface"
          test -s "$baseHtml/Data-Maybe.html"
          mkdir html
          # Linuwial is the default in 2.23; explicitly include Ocean as well.
          GHCRTS=-K50M bounded ${package}/${layout.haddock} --html --hoogle --quickjump \
            --built-in-themes --hyperlinked-source --package-name=native-fixture --package-version=8.8.4 \
            --read-interface="$baseHtml,$baseHtml/src,$baseInterface" \
            --dump-interface=html/documented.haddock \
            --optghc=-H32m --optghc=-optc-std=gnu89 -o html Documented.hs >&2
          for asset in Documented.html linuwial.css ocean.css haddock-bundle.min.js \
            documented.haddock native-fixture.txt doc-index.json quick-jump.min.js quick-jump.css \
            src/Documented.html src/style.css src/highlight.js; do
            test -s "html/$asset" || { printf 'Haddock generated no %s\n' "$asset" >&2; exit 1; }
          done
          ${tools.grep}/bin/grep -F 'answer :: Int' html/native-fixture.txt >&2
          ${tools.grep}/bin/grep -F 'src/Documented.html' html/Documented.html >&2
          ${tools.grep}/bin/grep -F 'answer' html/src/Documented.html >&2
          ${tools.grep}/bin/grep -F 'A documented answer' html/Documented.html >&2
          # 2.23 emits native HTML details with direct instance anchors.
          ${tools.grep}/bin/grep -F 'id="i:DocumentedClass"' html/Documented.html >&2
          ${tools.grep}/bin/grep -F 'id="i:DocumentedValue"' html/Documented.html >&2
          # Public reexports retain their named HTML id anchors.
          ${tools.grep}/bin/grep -F 'id="v:isJust"' html/Documented.html >&2
        )
        ${
          if features.compilerProfiling then
            ''
              mkdir compiler-profile
              (
                cd compiler-profile
                cp ${./Backend.hs} Main.hs
                bounded ${ghc} +RTS -K50M -p -RTS --make -O Main.hs -o answer >&2
                test "$(bounded ./answer)" = 42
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
