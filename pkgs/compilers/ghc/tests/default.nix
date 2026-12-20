args@{ package, context, ... }:
if package.version == "9.14.2" then
  import ./9.14.2/default.nix args
else if package.version == "9.12.4" then
  import ./9.12.4/default.nix args
else if package.version == "9.4.8" then
  import ./9.4.8/default.nix args
else if package.version == "9.0.2" then
  import ./9.0.2/default.nix args
else if package.version == "8.8.4" then
  import ./8.8.4/default.nix args
else if package.version == "8.0.2" then
  import ./8.0.2/default.nix args
else if package.version == "7.8.4" then
  import ./7.8.4/default.nix args
else if package.version == "7.4.2" then
  import ./7.4.2/default.nix args
else if package.version == "6.12.3" then
  import ./6.12.3/default.nix args
else if package.version == "6.10.4" then
  import ./6.10.4/default.nix args
else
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
          test "$(${ghc} --numeric-version)" = '${package.version}'
          test "$(${ghcPkg} --version)" = 'GHC package manager version ${package.version}'
          test -x ${package}/${layout.nativeExecutable}
          test -x ${package}/${layout.nativePackageManager}
          top="$(${ghc} --print-libdir)"
          test "$top" = '${package}/${layout.topDirectory}'
          for name in ${builtins.concatStringsSep " " features.enabledPackages}; do
            ${ghcPkg} --simple-output list "$name" > package.txt
            ${tools.grep}/bin/grep -E "(^| )$name-[0-9]" package.txt >&2
          done
          for packageId in base-2.1 stm-2.1 fgl-5.3 X11-1.2 arrows-0.2 unix-1.0; do
            ${ghcPkg} --simple-output list "$packageId" > package-version.txt
            ${tools.grep}/bin/grep -E "(^| )$packageId( |$)" package-version.txt >&2
          done
          ${ghcPkg} field readline extra-libraries > readline-libraries.txt
          ${tools.grep}/bin/grep -w readline readline-libraries.txt >&2
          ${tools.grep}/bin/grep -w '${features.terminalLibrary}' readline-libraries.txt >&2
          ${ghcPkg} field readline library-dirs > readline-dirs.txt
          ${tools.grep}/bin/grep -F '${spec.readline}/lib' readline-dirs.txt >&2
          ${tools.grep}/bin/grep -F '${spec.ncurses}/lib' readline-dirs.txt >&2
          ${ghcPkg} field readline ld-options > readline-ld-options.txt
          for directory in '${spec.readline}/lib' '${spec.ncurses}/lib'; do
            ${tools.grep}/bin/grep -F -- "-Wl,-rpath,$directory" readline-ld-options.txt >&2
          done
          ${ghcPkg} field readline include-dirs > readline-includes.txt
          ${tools.grep}/bin/grep -F '${spec.readline}/include' readline-includes.txt >&2
          ${ghcPkg} field X11 cc-options > x11-cc-options.txt
          ${tools.grep}/bin/grep -F '${spec.libx11}/include' x11-cc-options.txt >&2
          ${tools.grep}/bin/grep -F '${spec.xorgproto}/include' x11-cc-options.txt >&2
          ${ghcPkg} field X11 ld-options > x11-ld-options.txt
          ${tools.grep}/bin/grep -F -- '-Wl,-rpath,${spec.libx11}/lib' x11-ld-options.txt >&2
          for directory in ${
            builtins.concatStringsSep " " (map (p: "'${p}/lib'") spec.libx11.specification.runtime.libraries)
          }; do
            ${tools.grep}/bin/grep -F -- "-Wl,-rpath-link,$directory" x11-ld-options.txt >&2
          done
          ${ghcPkg} field rts library-dirs > rts-library-dirs.txt
          ${tools.grep}/bin/grep -F '${spec.gmp}/lib' rts-library-dirs.txt >&2
          ${ghcPkg} field rts ld-options > rts-ld-options.txt
          ${tools.grep}/bin/grep -F -- '-Wl,-rpath,${spec.gmp}/lib' rts-ld-options.txt >&2
          test -s "$top/include/HsTime.h"
          test -s "$top/include/HsTimeConfig.h"
          find "$top" -type f -name '*.a' > archives.txt
          for way in ${builtins.concatStringsSep " " features.runtimeWays}; do
            ${tools.grep}/bin/grep -E "/libHSrts_$way[.]a$" archives.txt >&2
          done
          for way in ${builtins.concatStringsSep " " features.libraryWays}; do
            ${tools.grep}/bin/grep -E "/libHSbase_$way[.]a$" archives.txt >&2
          done
          ${tools.binutils}/bin/nm -g --defined-only "$top/libHSrts.a" > rts-symbols.txt
          for symbol in mp_tmp1 mp_tmp2 mp_tmp_w; do
            ${tools.grep}/bin/grep -E "[[:space:]][BCD][[:space:]]$symbol$" rts-symbols.txt >&2
          done
          prelude=$(find "$top" -type f -name Prelude.hi -print -quit)
          test -s "$prelude"
          ${ghc} --show-iface "$prelude" > prelude.iface
          ${tools.grep}/bin/grep -F Prelude prelude.iface >&2
          baseCbits=$(find "$top" -type f -name libHSbase_cbits.a -print -quit)
          test -s "$baseCbits"
          ${tools.binutils}/bin/nm -g --defined-only "$baseCbits" > base-cbits-symbols.txt
          ${tools.grep}/bin/grep -E '[[:space:]]T[[:space:]]pPrPr_disableITimers$' base-cbits-symbols.txt >&2
          cp -r ${comparison}/shipped comparison
          cp -r ${comparison}/regenerated regenerated
          chmod -R u+w comparison regenerated
          (
            cd comparison
            ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${./generated-eof-backport.patch} > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
            cat patch.log >&2
            if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
          )
          for source in ${builtins.concatStringsSep " " features.generatedSources}; do
            test -s '${comparison}/shipped/'"$source"
            ${spec.runtime.shell}/bin/bash ${comparison}/cmp-generated.sh \
              "regenerated/$source" "comparison/$source" >&2
          done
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
          for mode in vanilla profiling debug debug-profiling ${
            if features.ticky then "ticky" else ""
          } threaded threaded-debug; do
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
              threaded) flags=(-threaded) ;;
              threaded-debug) flags=(-threaded -debug) ;;
            esac
            case "$mode" in
              threaded*) ${if features.smp then "rts+=(-N2); export TVP_GHC_SMP=YES" else ":"} ;;
            esac
            (
              cd "$mode"
              printf '%s\n' "ghc: installed ${features.profile} consumer $mode" >&2
              ${ghc} +RTS -K50M -RTS --make -O -fglasgow-exts "''${flags[@]}" \
                -package haskell-src -package network -package parsec -package QuickCheck \
                -package unix -package readline -package mtl -package regex-compat -package regex-posix \
                -package Cabal -package fgl -package HUnit -package time -package html -package xhtml \
                -package cgi -package arrows -package stm Main.hs -o consumer >&2
              run_consumer() {
                printf '%s\n' "ghc: runtime $mode +RTS $*" >&2
                ./consumer +RTS "$@" -RTS > runtime.stdout 2> runtime.stderr || { cat runtime.stderr >&2; exit 1; }
                cat runtime.stderr >&2
                test "$(cat runtime.stdout)" = ghc-consumer-ok || { cat runtime.stdout >&2; exit 1; }
              }
              # Original RTS forkProcess requires N1. Preserve that assertion
              # in threaded ways as well as the separate N2 SMP execution.
              case "$mode" in
                threaded*) ${
                  if features.smp then
                    ''
                      export TVP_GHC_SMP=NO
                      run_consumer -N1
                      export TVP_GHC_SMP=YES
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
                ticky)
                  test -s consumer.ticky
                  ${tools.grep}/bin/grep -E 'ALLOCATIONS: [1-9][0-9]*' consumer.ticky >&2
                  ${tools.grep}/bin/grep -E 'ENTERS: [1-9][0-9]*' consumer.ticky >&2
                  ;;
              esac
            )
          done
          mkdir graphics integer-zero
          for mode in vanilla profiling; do
            (
              mkdir "graphics/$mode"
              cd "graphics/$mode"
              flags=()
              if test "$mode" = profiling; then flags=(-prof -auto-all); fi
              cp ${./Graphics.hs} Main.hs
              ${ghc} +RTS -K50M -RTS --make -O "''${flags[@]}" -package X11 -package HGL Main.hs -o graphics >&2
              test "$(./graphics)" = ghc-graphics-ok
            )
          done
          (
            cd integer-zero
            tar -xzf ${spec.referenceSource} --strip-components=1 --wildcards '*/common/test/GmpZero.hs'
            cp common/test/GmpZero.hs Main.hs
            ${ghc} +RTS -K50M -RTS --make -O Main.hs -o integer-zero >&2
            test "$(./integer-zero)" = '(2400000,0)'
          )
          printf '%s\n' ghc-consumers-ok
        '';
        expected = "ghc-consumers-ok";
      };
      tooling = {
        tools = [ tools.grep ];
        script = environment + ''
          mkdir hsc2hs api via-c
          (
            cd hsc2hs
            cp ${./Constants.hsc} Constants.hsc
            cp ${./ConstantsMain.hs} Main.hs
            ${package}/${layout.hsc2hs} -v Constants.hsc >&2
            test -s Constants.hs
            ${ghc} +RTS -K50M -RTS --make -O Main.hs -o constants >&2
            test "$(./constants)" = ghc-hsc2hs-ok
          )
          (
            cd api
            cp ${./CompilerApi.hs} Main.hs
            ${ghc} +RTS -K50M -RTS --make -package ghc Main.hs -o api >&2
            test "$(./api)" = ghc-api-ok
          )
          (
            cd via-c
            cp ${./Backend.hs} Main.hs
            ${ghc} +RTS -K50M -RTS --make -v -O2 -fvia-C -split-objs Main.hs -o via-c >build.stdout 2>build.stderr || { cat build.stderr >&2; exit 1; }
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
                  cp ${./Backend.hs} Main.hs
                  ${ghc} +RTS -K50M -RTS --make -O -fasm ${
                    if features.splitObjects then "-split-objs" else ""
                  } Main.hs -o native >&2
                  test "$(./native)" = '42'
                )
              ''
            else
              ""
          }
          ${
            if features.ghci then
              ''
                test "$(${ghc} -v0 -ignore-dot-ghci -e 'putStrLn "ghc-interpreter-ok"')" = ghc-interpreter-ok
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
                  cp ${./TemplateHaskell.hs} Main.hs
                  ${ghc} +RTS -K50M -RTS --make -fglasgow-exts -fth -package template-haskell Main.hs -o th >&2
                  test "$(./th)" = '42'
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
