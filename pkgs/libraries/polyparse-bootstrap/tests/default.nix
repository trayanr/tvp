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
    plain = consumer ./plain.hs "plain-ok";
    streams = consumer ./streams.hs "streams-ok";
    alternatives = consumer ./alternatives.hs "alternatives-ok";
  };
}
