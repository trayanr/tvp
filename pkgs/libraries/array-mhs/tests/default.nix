{ package, context, ... }:
let
  microhs = package.tvp.declaredTestDependencies.microhs;
  modules = "${package}/${package.specification.sourceLayout.moduleDirectory}";
  consumer = fixture: expected: flags: {
    tools = [ microhs ];
    script = ''
      cp ${fixture} Main.hs
      printf '%s\n' 'array-mhs: compile installed modules' >&2
      ${microhs}/bin/mhs -a ${flags} -i -i. -i${modules} -i${microhs}/lib Main -oconsumer >&2
      printf '%s\n' 'array-mhs: execute native consumer' >&2
      ./consumer
    '';
    inherit expected;
  };
in
context.mkSuite {
  inherit package;
  tests = {
    immutable = consumer ./immutable.hs "array-immutable-ok" "";
    mutable = consumer ./mutable.hs "array-mutable-ok" (
      if package.specification.buildFeatures.mutableArrayIdentity then "-DTVP_ARRAY_IDENTITY_EQ" else ""
    );
    storable = consumer ./storable.hs "array-storable-ok" "";
  };
}
