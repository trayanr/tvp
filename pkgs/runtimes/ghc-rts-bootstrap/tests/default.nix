{ package, context, ... }:
let
  tools = package.specification.base.tools;
  headers = "${package}/${package.specification.sourceLayout.headerDirectory}";
  archive = "${package}/${package.specification.sourceLayout.archive}";
  gmp = package.specification.gmp;
in
context.mkSuite {
  inherit package;
  tests = {
    archive = {
      tools = [
        tools.binutils
        tools.diffutils
        tools.grep
      ];
      script = ''
        ${tools.binutils}/bin/ar t ${archive} | sort > members
        test "$(wc -l < members)" = 78
        ${tools.diffutils}/bin/cmp ${package}/${package.specification.sourceLayout.objectInventory} members
        ${tools.binutils}/bin/nm -g --defined-only ${archive} > symbols
        for symbol in StgRun hs_init allocate static_objects stg_ap_stack_entries __int_encodeDouble; do
          ${tools.grep}/bin/grep -E " [A-Za-z] $symbol$" symbols >&2
        done
        printf '%s\n' ghc-rts-archive-ok
      '';
      expected = "ghc-rts-archive-ok";
    };
    floating = {
      tools = [ tools.gcc ];
      script = ''
        ${tools.gcc}/bin/gcc -std=gnu89 -O2 -fwrapv -fno-strict-aliasing -fno-pie -no-pie \
          -DNO_REGS -DUSE_MINIINTERPRETER -D__GLASGOW_HASKELL__=622 -I${headers} \
          ${./floating.c} ${archive} -L${gmp}/lib -Wl,-rpath,${gmp}/lib -lgmp -lm -o floating
        ./floating
      '';
      expected = "ghc-rts-floating-ok";
    };
  };
}
