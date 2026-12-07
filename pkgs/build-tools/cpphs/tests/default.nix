{ package, context, ... }:
let
  tools = package.specification.base.tools;
  microhs = package.specification.microhs;
  polyparse = package.specification.polyparse;
  bintools = package.specification.base.compiler.bintools;
  moduleFlags = "-a -i -i. -i${microhs}/cpphscompat -i${polyparse}/${polyparse.specification.sourceLayout.moduleDirectory} -i${microhs}/lib";
in
context.mkSuite {
  inherit package;
  tests = {
    native = {
      tools = [
        tools.python
        bintools
      ];
      script = ''
        cp -r ${./.} checks
        ${tools.python}/bin/python3 -B checks/native.py ${package}/bin/cpphs ${bintools}/bin/readelf
      '';
      expected = "cpphs-native-ok";
    };
    library = {
      tools = [
        microhs
        tools.python
      ];
      script = ''
        cp -r ${./.} checks
        cp checks/library.hs Main.hs
        ${microhs}/bin/mhs ${moduleFlags} -i${package}/${package.specification.sourceLayout.moduleDirectory} Main -oconsumer >&2
        ${tools.python}/bin/python3 -B checks/library.py "$PWD/consumer"
      '';
      expected = "cpphs-library-ok";
    };
    fixedpoint = {
      tools = [
        microhs
        tools.diffutils
      ];
      script = ''
        cd ${package}/${package.specification.sourceLayout.moduleDirectory}
        MHSCPPHS=${package}/bin/cpphs ${microhs}/bin/mhs -z -XCPP ${moduleFlags} cpphs.hs -o"$TMPDIR/cpphs3.c" >&2
        ${tools.diffutils}/bin/cmp ${package}/${package.specification.sourceLayout.generatedSource} "$TMPDIR/cpphs3.c"
        printf cpphs-fixedpoint-ok
      '';
      expected = "cpphs-fixedpoint-ok";
    };
  };
}
