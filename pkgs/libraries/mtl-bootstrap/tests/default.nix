{ package, context, ... }:
let
  microhs = package.tvp.declaredTestDependencies.microhs;
  transformers = package.tvp.declaredDependencies.transformers;
  moduleDir = "${package}/${package.specification.sourceLayout.moduleDirectory}";
  transformerModules = "${transformers}/${transformers.specification.sourceLayout.moduleDirectory}";
  consumer = fixture: expected: {
    tools = [ microhs ];
    script = ''
      test "$(cat ${package}/${package.specification.sourceLayout.dependencyPaths})" = '${transformerModules}'
      cp ${fixture} Main.hs
      printf '%s\n' 'mtl consumer: compile installed modules' >&2
      ${microhs}/bin/mhs -a -i -i. -i${moduleDir} -i${transformerModules} -i${microhs}/lib Main -oconsumer >&2
      printf '%s\n' 'mtl consumer: execute native consumer' >&2
      ./consumer
    '';
    inherit expected;
  };
in
context.mkSuite {
  inherit package;
  tests = {
    classes = consumer ./classes.hs "reader-state-rws-ok";
    effects = consumer ./effects.hs "writer-error-ok";
    control = consumer ./control.hs "continuation-accum-select-ok";
  };
}
