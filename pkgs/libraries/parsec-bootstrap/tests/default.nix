{ package, context, ... }:
let
  dependencies = package.tvp.declaredDependencies;
  microhs = dependencies.microhs;
  modern = package.specification.buildFeatures.generalizedStreams;
  modules = "${package}/${package.specification.sourceLayout.moduleDirectory}";
  mtl = if modern then dependencies.mtl else null;
  transformers = if modern then dependencies.transformers else null;
  mtlModules = if modern then "${mtl}/${mtl.specification.sourceLayout.moduleDirectory}" else "";
  transformerModules =
    if modern then "${transformers}/${transformers.specification.sourceLayout.moduleDirectory}" else "";
  roots =
    (
      if modern then
        [
          mtlModules
          transformerModules
        ]
      else
        [ ]
    )
    ++ [ "${microhs}/lib" ];
  providerFlags = builtins.concatStringsSep " " (map (root: "-i${root}") roots);
  compiler =
    (if modern then "MHSCPPHS=${dependencies.cpphs}/bin/cpphs " else "") + "${microhs}/bin/mhs";
  consumer = fixture: expected: {
    tools = [ microhs ];
    script = ''
      test "$(cat ${package}/${package.specification.sourceLayout.dependencyPaths})" = '${builtins.concatStringsSep "\n" roots}'
      cp ${fixture} Main.hs
      printf '%s\n' 'parsec: compile complete installed source interfaces' >&2
      ${compiler} -a -i -i. -i${modules} ${providerFlags} Main -oconsumer >&2
      printf '%s\n' 'parsec: execute native consumer' >&2
      ./consumer
    '';
    inherit expected;
  };
in
context.mkSuite {
  inherit package;
  tests = {
    semantics = consumer (
      if modern then ./semantics.hs else ./legacy-semantics.hs
    ) "parsec-semantics-ok";
    streams = consumer (if modern then ./streams.hs else ./primops.hs) (
      if modern then "parsec-streams-ok" else "parsec-primops-ok"
    );
    toolkit = consumer (if modern then ./toolkit.hs else ./legacy-toolkit.hs) "parsec-toolkit-ok";
  };
}
