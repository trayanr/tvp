{ package, context, ... }:
let
  spec = package.specification;
  tools = spec.base.tools;
  layout = spec.sourceLayout;
  ghc = "${package}/${layout.executable}";
  ghcPkg = "${package}/${layout.packageManager}";
  top = "${package}/${layout.topDirectory}";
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
        tools.binutils
      ];
      script = environment + ''
        test "$(${ghc} --numeric-version)" = '6.2.2'
        test "$(${ghcPkg} --version)" = 'GHC package manager version 6.2.2'
        test -x ${package}/${layout.nativeExecutable}
        test -x ${package}/${layout.nativePackageManager}
        ${ghcPkg} -l > packages.txt
        for name in base haskell98 haskell-src network parsec QuickCheck unix readline rts \
          lang concurrent posix util data text net hssource; do
          ${tools.grep}/bin/grep -w "$name" packages.txt >&2
        done
        ${ghcPkg} -s base --field import_dirs > imports.txt
        # ghc-pkg exposes the relocatable field; GHC resolves it through -B.
        ${tools.grep}/bin/grep -F -x '$libdir/imports' imports.txt >&2
        test "$(${ghc} --print-libdir)" = '${top}'
        ${tools.binutils}/bin/nm -g --defined-only ${top}/libHSunix_cbits.a > unix-symbols.txt
        ${tools.grep}/bin/grep -E '[[:space:]]T[[:space:]]pPrPr_disableITimers$' unix-symbols.txt >&2
        ${ghcPkg} -s readline --field extra_libraries > readline-libraries.txt
        ${tools.grep}/bin/grep -w readline readline-libraries.txt >&2
        ${tools.grep}/bin/grep -w '${spec.buildFeatures.terminalLibrary}' readline-libraries.txt >&2
        ${ghcPkg} -s readline --field include_dirs > readline-includes.txt
        ${tools.grep}/bin/grep -F '${spec.readline}/include' readline-includes.txt >&2
        for way in p t thr thr_p debug debug_p thr_debug thr_debug_p; do
          test -s ${top}/libHSrts_$way.a
        done
        for way in p t; do test -s ${top}/libHSbase_$way.a; done
        ${ghc} --show-iface ${top}/imports/Prelude.hi > prelude.iface
        ${tools.grep}/bin/grep -F Prelude prelude.iface >&2
        if test -e ${package}/bin/ghci; then exit 1; fi
        printf '%s\n' ghc-installed-interfaces-ok
      '';
      expected = "ghc-installed-interfaces-ok";
    };
    consumers = {
      script = environment + ''
        export TVP_EXPECTED_SYSTEM_SHELL=${spec.runtime.shell}/bin/bash
        export TVP_SYSTEM_READLINK=${tools.coreutils}/bin/readlink
        cp ${./Consumer.hs} Consumer.hs
        for mode in vanilla profiling threaded threaded-profiling debug debug-profiling threaded-debug threaded-debug-profiling ticky; do
          mkdir "$mode"
          cp Consumer.hs "$mode/Main.hs"
          flags=()
          case "$mode" in
            profiling) flags=(-prof -auto-all) ;;
            threaded) flags=(-threaded) ;;
            threaded-profiling) flags=(-threaded -prof -auto-all) ;;
            debug) flags=(-debug) ;;
            debug-profiling) flags=(-debug -prof -auto-all) ;;
            threaded-debug) flags=(-threaded -debug) ;;
            threaded-debug-profiling) flags=(-threaded -debug -prof -auto-all) ;;
            ticky) flags=(-ticky) ;;
          esac
          (
            cd "$mode"
            ${ghc} +RTS -K50M -RTS --make -O -fglasgow-exts "''${flags[@]}" \
              -package haskell-src -package network -package parsec -package QuickCheck \
              -package unix -package readline Main.hs -o consumer >&2
            case "$mode" in
              ticky)
                test "$(./consumer +RTS -rconsumer.ticky -RTS)" = ghc-installed-consumer-ok
                test -s consumer.ticky
                ${tools.grep}/bin/grep -F 'ALLOCATIONS:' consumer.ticky >&2
                ${tools.grep}/bin/grep -F 'ENTERS:' consumer.ticky >&2
                ;;
              *profiling)
                test "$(./consumer +RTS -p -RTS)" = ghc-installed-consumer-ok
                test -s consumer.prof
                ${tools.grep}/bin/grep -F 'COST CENTRE' consumer.prof >&2
                ${tools.grep}/bin/grep -F 'total time' consumer.prof >&2
                ;;
              *) test "$(./consumer)" = ghc-installed-consumer-ok ;;
            esac
          )
        done
        mkdir integer-zero
        (
          cd integer-zero
          tar -xzf ${spec.referenceSource} --strip-components=1 --wildcards '*/common/test/GmpZero.hs'
          cp common/test/GmpZero.hs Main.hs
          ${ghc} +RTS -K50M -RTS --make -O Main.hs -o integer-zero >&2
          test "$(./integer-zero)" = '(2400000,0)'
        )
        printf '%s\n' ghc-installed-consumers-ok
      '';
      tools = [
        tools.grep
        tools.gnutar
        tools.gzip
      ];
      expected = "ghc-installed-consumers-ok";
    };
    hsc2hs = {
      script = environment + ''
        cp ${./Constants.hsc} Constants.hsc
        cp ${./ConstantsMain.hs} Main.hs
        ${package}/${layout.hsc2hs} Constants.hsc >&2
        test -s Constants.hs
        ${ghc} +RTS -K50M -RTS --make -O Main.hs -o constants >&2
        ./constants
      '';
      expected = "ghc-installed-hsc2hs-ok";
    };
  };
}
