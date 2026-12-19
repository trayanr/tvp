{ package, context, ... }:
let
  microhs = package.tvp.declaredTestDependencies.microhs;
  moduleDir = "${package}/${package.specification.sourceLayout.moduleDirectory}";
  consumer = fixture: expected: {
    tools = [ microhs ];
    script = ''
      cp ${fixture} Main.hs
      ${microhs}/bin/mhs -a -i -i. -i${moduleDir} -i${microhs}/lib Main -oconsumer >&2
      ./consumer
    '';
    inherit expected;
  };
in
context.mkSuite {
  inherit package;
  tests = {
    state = consumer ./state_reader_rws.hs "state-reader-rws-ok";
    control = consumer ./writer_control.hs "writer-control-ok";
    functors = consumer ./functors.hs "functors-ok";
  };
}
