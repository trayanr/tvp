{ package, context, ... }:
let
  dependencies = package.tvp.declaredDependencies;
  microhs = dependencies.microhs;
  modules = "${package}/${package.specification.sourceLayout.moduleDirectory}";
  consumer = fixture: expected: {
    tools = [ microhs ];
    script = ''
      test "$(cat ${package}/${package.specification.sourceLayout.dependencyPaths})" = '${microhs}/lib'
      cp ${fixture} Main.hs
      printf '%s\n' 'parsec: compile complete installed source interfaces' >&2
      ${microhs}/bin/mhs -a -i -i. -i${modules} -i${microhs}/lib Main -oconsumer >&2
      printf '%s\n' 'parsec: execute native consumer' >&2
      ./consumer
    '';
    inherit expected;
  };
in
context.mkSuite {
  inherit package;
  tests = {
    semantics = consumer ./legacy-semantics.hs "parsec-semantics-ok";
    streams = consumer ./primops.hs "parsec-primops-ok";
    toolkit = consumer ./legacy-toolkit.hs "parsec-toolkit-ok";
  };
}
