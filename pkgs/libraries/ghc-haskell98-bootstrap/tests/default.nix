{ package, context, ... }:
let
  tools = package.specification.base.tools;
  host = package.specification.ghc;
  targetBase = package.specification.targetBase;
  rts = package.specification.rts;
  gmp = package.specification.gmp;
  layout = package.specification.sourceLayout;
  top = "${package}/${layout.topDirectory}";
  modules = "${package}/${layout.moduleDirectory}";
  headers = "${rts}/${rts.specification.sourceLayout.headerDirectory}";
  native = output: ''
    export LC_ALL=C LANG=C TZ=UTC0 TVP_H98_FIXTURE=controlled
    ${host}/bin/ghc-bootstrap -B${top} -v0 -C -O -package haskell98 Main.hs -o Main.hc >&2
    test -s Main.hc
    test -s Main.hi
    ${tools.gcc}/bin/gcc -c -x c -std=gnu89 -O -fwrapv -fno-strict-aliasing -fno-pie \
      -DNO_REGS -DUSE_MINIINTERPRETER -D__GLASGOW_HASKELL__=602 \
      -Wno-error=implicit-function-declaration -Wno-error=implicit-int \
      -Wno-error=int-conversion -Wno-error=incompatible-pointer-types \
      -I${headers} -I${targetBase}/${targetBase.specification.sourceLayout.headerDirectory} \
      -include ${headers}/Stg.h Main.hc -o Main.o >&2
    mapfile -t roots < ${targetBase}/${targetBase.specification.sourceLayout.linkOptions}
    test "''${#roots[@]}" = 32
    ${tools.gcc}/bin/gcc -no-pie Main.o "''${roots[@]}" -Wl,--start-group \
      ${package}/${layout.archive} \
      ${targetBase}/${targetBase.specification.sourceLayout.archive} \
      ${targetBase}/${targetBase.specification.sourceLayout.cbitsArchive} \
      ${rts}/${rts.specification.sourceLayout.archive} -Wl,--end-group \
      -L${gmp}/lib -Wl,-rpath,${gmp}/lib -lgmp -lm -ldl -o ${output} >&2
    ./${output} compat-98
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [
        tools.binutils
        tools.diffutils
        tools.grep
      ];
      script = ''
        export LC_ALL=C LANG=C TZ=UTC0
        order=${package}/${layout.moduleOrder}
        test "$(wc -l < "$order")" = 30
        test "$(sort -u "$order" | wc -l)" = 30
        : > expected-members
        while IFS= read -r name; do
          test -s ${modules}/"$name.hi"
          test -s ${modules}/"$name.hc"
          ${host}/bin/ghc-bootstrap -B${top} --show-iface ${modules}/"$name.hi" > module.iface
          ${tools.grep}/bin/grep -F "$name" module.iface >&2
          printf '%s.o\n' "$name" >> expected-members
        done < "$order"
        sort -o expected-members expected-members
        ${tools.binutils}/bin/ar t ${package}/${layout.archive} | sort > members
        ${tools.diffutils}/bin/cmp expected-members members
        printf '%s\n' ghc-haskell98-interfaces-ok
      '';
      expected = "ghc-haskell98-interfaces-ok";
    };
    arithmetic = {
      tools = [ tools.gcc ];
      script = ''
        cp ${./Arithmetic.hs} Main.hs
        ${native "arithmetic"}
      '';
      expected = "ghc-haskell98-arithmetic-ok";
    };
    system-ffi = {
      tools = [ tools.gcc ];
      script = ''
        cp ${./SystemFFI.hs} Main.hs
        ${native "system-ffi"}
      '';
      expected = "ghc-haskell98-system-ffi-ok";
    };
  };
}
