{ package, context, ... }:
let
  dependencies = package.tvp.declaredDependencies;
  microhs = dependencies.microhs;
  modules = "${package}/${package.specification.sourceLayout.moduleDirectory}";
  arrays = "${dependencies.array}/${dependencies.array.specification.sourceLayout.moduleDirectory}";
  flags = if package.specification.buildFeatures.setMerge then "-DTVP_CONTAINERS_SET_MERGE" else "";
  consumer = fixture: expected: {
    tools = [ microhs ];
    script = ''
      expected='${arrays}
      ${microhs}/lib'
      test "$(cat ${package}/${package.specification.sourceLayout.dependencyPaths})" = "$expected"
      cp ${fixture} Main.hs
      printf '%s\n' 'containers: compile installed modules' >&2
      ${microhs}/bin/mhs -a ${flags} -i -i. -i${modules} -i${arrays} -i${microhs}/lib Main -oconsumer >&2
      printf '%s\n' 'containers: execute native consumer' >&2
      ./consumer
    '';
    inherit expected;
  };
in
context.mkSuite {
  inherit package;
  tests = {
    maps = consumer ./maps.hs "containers-maps-ok";
    sets-merge = consumer ./sets-merge.hs "containers-sets-merge-ok";
    graph-sequence = consumer ./graph-sequence.hs "containers-graph-sequence-ok";
  };
}
