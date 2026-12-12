{ package, context, ... }:
let
  tools = package.specification.base.tools;
  host = package.specification.ghc;
  rts = package.specification.rts;
  gmp = package.specification.gmp;
  layout = package.specification.sourceLayout;
  top = "${package}/${layout.topDirectory}";
  modules = "${package}/${layout.moduleDirectory}";
  headers = "${rts}/${rts.specification.sourceLayout.headerDirectory}";
  native = output: ''
    export LC_ALL=C LANG=C TZ=UTC0
    ${host}/bin/ghc-bootstrap -B${top} -v0 -C -O Main.hs -o Main.hc >&2
    test -s Main.hc
    test -s Main.hi
    ${tools.gcc}/bin/gcc -c -x c -std=gnu89 -O -fwrapv -fno-strict-aliasing -fno-pie \
      -DNO_REGS -DUSE_MINIINTERPRETER -D__GLASGOW_HASKELL__=602 \
      -Wno-error=implicit-function-declaration -Wno-error=implicit-int \
      -Wno-error=int-conversion -Wno-error=incompatible-pointer-types \
      -I${headers} -I${package}/${layout.headerDirectory} -include ${headers}/Stg.h \
      Main.hc -o Main.o >&2
    mapfile -t roots < ${package}/${layout.linkOptions}
    test "''${#roots[@]}" = 32
    ${tools.gcc}/bin/gcc -no-pie Main.o "''${roots[@]}" \
      -Wl,--start-group ${package}/${layout.archive} ${package}/${layout.cbitsArchive} \
      ${rts}/${rts.specification.sourceLayout.archive} -Wl,--end-group \
      -L${gmp}/lib -Wl,-rpath,${gmp}/lib -lgmp -lm -ldl -o ${output} >&2
    ./${output}
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [
        tools.binutils
        tools.grep
      ];
      script = ''
        export LC_ALL=C LANG=C TZ=UTC0
        order=${package}/${layout.moduleOrder}
        test "$(wc -l < "$order")" = 147
        test "$(sort -u "$order" | wc -l)" = 147
        while IFS= read -r name; do
          stem=${modules}/"''${name//./\/}"
          test -s "$stem.hi"
          test -s "$stem.hc"
        done < "$order"
        ${tools.binutils}/bin/ar t ${package}/${layout.archive} > members
        test "$(wc -l < members)" = 148
        test "$(sort -u members | wc -l)" = 148
        ${tools.grep}/bin/grep -F -x Control_Concurrent_stub.o members >&2
        test -s ${package}/${layout.cbitsArchive}
        system_call='execl("${package.specification.runtime.shell}/bin/bash", "sh", "-c", cmd, NULL);'
        test "$(${tools.grep}/bin/grep -o -F "$system_call" ${modules}/cbits/system.c | wc -l)" = 1
        if ${tools.grep}/bin/grep -F '"/bin/sh"' ${modules}/cbits/system.c; then
          printf '%s\n' 'Installed System.system source retains an ambient shell.' >&2
          exit 1
        fi
        ${tools.binutils}/bin/ar p ${package}/${layout.cbitsArchive} system.o > system.o
        test -s system.o
        ${tools.binutils}/bin/strings -a system.o > system.strings
        ${tools.grep}/bin/grep -x -F '${package.specification.runtime.shell}/bin/bash' system.strings >&2
        if ${tools.grep}/bin/grep -x -F /bin/sh system.strings; then
          printf '%s\n' 'Installed System.system object retains an ambient shell.' >&2
          exit 1
        fi
        for name in GHC.PrimopWrappers System.CPUTime System.Time System.Posix.Signals Text.Regex.Posix; do
          stem=${modules}/"''${name//./\/}"
          ${host}/bin/ghc-bootstrap -B${top} --show-iface "$stem.hi" > module.iface
          ${tools.grep}/bin/grep -F "$name" module.iface >&2
        done
        printf '%s\n' ghc-base-interfaces-ok
      '';
      expected = "ghc-base-interfaces-ok";
    };
    native = {
      tools = [ tools.gcc ];
      script = ''
        export TVP_EXPECTED_SYSTEM_SHELL=${package.specification.runtime.shell}/bin/bash
        export TVP_SYSTEM_READLINK=${tools.coreutils}/bin/readlink
        cp ${./Native.hs} Main.hs
        ${native "base-check"}
      '';
      expected = "ghc-base-native-ok";
    };
    integer-zero = {
      tools = [
        tools.gcc
        tools.gnutar
        tools.gzip
      ];
      script = ''
        # Consume the attributed reference's actual GMP/GC regression fixture.
        mkdir reference
        ${tools.gnutar}/bin/tar -xzf ${package.specification.referenceSource} \
          --strip-components=1 -C reference
        cp reference/common/test/GmpZero.hs Main.hs
        ${native "integer-zero"}
      '';
      expected = "(2400000,0)";
    };
  };
}
