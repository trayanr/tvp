{ package, context, ... }:
let
  tools = package.specification.base.tools;
  layout = package.specification.sourceLayout;
  ghc = "${package}/${layout.executable}";
  targetBase = package.specification.targetBase;
  haskell98 = package.specification.haskell98;
  rts = package.specification.rts;
  gmp = package.specification.gmp;
  headers = "${rts}/${rts.specification.sourceLayout.headerDirectory}";
  environment = ''
    export LC_ALL=C LANG=C TZ=UTC0
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [ tools.grep ];
      script = environment + ''
        test "$(${ghc} --numeric-version)" = '6.2.2'
        # This is now the real GHC RTS, rather than the MicroHs host runtime.
        test "$(${ghc} +RTS -K8M -RTS --numeric-version)" = '6.2.2'
        test -x ${package}/${layout.nativeExecutable}
        order=${package}/${layout.moduleOrder}
        test "$(wc -l < "$order")" = 220
        cut -f1 "$order" | sort -u > modules
        test "$(wc -l < modules)" = 220
        while IFS=$'\t' read -r name source; do
          stem=${package}/${layout.compilerModuleDirectory}/"''${source%.*}"
          test -s "$stem.hi"
          test -s "$stem.hc"
          ${ghc} --show-iface "$stem.hi" > module.iface
          ${tools.grep}/bin/grep -F "$name" module.iface >&2
        done < "$order"
        printf '%s\n' ghc-native-interfaces-ok
      '';
      expected = "ghc-native-interfaces-ok";
    };
    native = {
      tools = [ tools.gcc ];
      script = environment + ''
        cp ${./Producer.hs} Producer.hs
        cp ${./Main.hs} Main.hs
        ${ghc} -v0 -C -O -cpp -fglasgow-exts -package haskell98 Producer.hs >&2
        ${ghc} -v0 -C -O -fglasgow-exts -package haskell98 Main.hs >&2
        for module in Producer Main; do
          test -s "$module.hi"
          test -s "$module.hc"
          ${tools.gcc}/bin/gcc -c -x c -std=gnu89 -O -fwrapv -fno-strict-aliasing -fno-pie \
            -DNO_REGS -DUSE_MINIINTERPRETER -D__GLASGOW_HASKELL__=602 \
            -Wno-error=implicit-function-declaration -Wno-error=implicit-int \
            -Wno-error=int-conversion -Wno-error=incompatible-pointer-types \
            -I${headers} -I${targetBase}/${targetBase.specification.sourceLayout.headerDirectory} \
            -include ${headers}/Stg.h "$module.hc" -o "$module.o" >&2
        done
        mapfile -t roots < ${targetBase}/${targetBase.specification.sourceLayout.linkOptions}
        test "''${#roots[@]}" = 32
        ${tools.gcc}/bin/gcc -no-pie Main.o Producer.o "''${roots[@]}" -Wl,--start-group \
          ${haskell98}/${haskell98.specification.sourceLayout.archive} \
          ${targetBase}/${targetBase.specification.sourceLayout.archive} \
          ${targetBase}/${targetBase.specification.sourceLayout.cbitsArchive} \
          ${rts}/${rts.specification.sourceLayout.archive} -Wl,--end-group \
          -L${gmp}/lib -Wl,-rpath,${gmp}/lib -lgmp -lm -ldl -o consumer >&2
        ./consumer
      '';
      expected = "ghc-native-consumer-ok";
    };
    diagnostics = {
      tools = [ tools.grep ];
      script = environment + ''
        cp ${./Producer.hs} Producer.hs
        cp ${./Invalid.hs} Invalid.hs
        ${ghc} -v0 -C -O -cpp -fglasgow-exts Producer.hs >&2
        ${ghc} --show-iface Producer.hi > producer.iface
        for name in Pick total; do
          ${tools.grep}/bin/grep -F "$name" producer.iface >&2
        done
        if ${ghc} -v0 -C -fglasgow-exts Invalid.hs > invalid.stdout 2> invalid.stderr; then
          printf '%s\n' 'native GHC accepted Bool as Int' >&2
          exit 1
        fi
        test -s invalid.stderr
        ${tools.grep}/bin/grep -F Int invalid.stderr >&2
        ${tools.grep}/bin/grep -F Bool invalid.stderr >&2
        printf '%s\n' ghc-native-diagnostics-ok
      '';
      expected = "ghc-native-diagnostics-ok";
    };
  };
}
