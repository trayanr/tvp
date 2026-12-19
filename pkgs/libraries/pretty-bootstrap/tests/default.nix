{ package, context, ... }:
let
  microhs = package.tvp.declaredDependencies.microhs;
  modules = "${package}/${package.specification.sourceLayout.moduleDirectory}";
  consumer = fixture: expected: {
    tools = [ microhs ];
    script = ''
      test "$(cat ${package}/${package.specification.sourceLayout.dependencyPaths})" = '${microhs}/lib'
      cp ${fixture} Main.hs
      printf '%s\n' 'pretty: compile installed modules' >&2
      ${microhs}/bin/mhs -a -i -i. -i${modules} -i${microhs}/lib Main -oconsumer >&2
      printf '%s\n' 'pretty: execute native consumer' >&2
      ./consumer
    '';
    inherit expected;
  };
in
context.mkSuite {
  inherit package;
  tests = {
    layout = consumer ./layout.hs "pretty-layout-ok";
    annotated-class = consumer ./annotated-class.hs "pretty-annotated-class-ok";
    glr-debug = consumer ./glr-debug.hs "pretty-glr-debug-ok";
  };
}
