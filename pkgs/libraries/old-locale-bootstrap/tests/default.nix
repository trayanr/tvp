{ package, context, ... }:
let
  microhs = package.tvp.declaredTestDependencies.microhs;
  modules = "${package}/${package.specification.sourceLayout.moduleDirectory}";
  consumer = fixture: expected: {
    tools = [ microhs ];
    script = ''
      cp ${fixture} Main.hs
      printf '%s\n' 'old-locale: compile installed module' >&2
      ${microhs}/bin/mhs -a -i -i. -i${modules} -i${microhs}/lib Main -oconsumer >&2
      printf '%s\n' 'old-locale: execute native consumer' >&2
      ./consumer
    '';
    inherit expected;
  };
in
context.mkSuite {
  inherit package;
  tests = {
    calendar = consumer ./calendar.hs "old-locale-calendar-ok";
    formats = {
      tools = [ microhs ];
      script = ''
        cp ${./formats.hs} Main.hs
        printf '%s\n' 'old-locale formats: compile native consumer' >&2
        ${microhs}/bin/mhs -a -i -i. -i${modules} -i${microhs}/lib Main -oconsumer >&2
        printf '%s\n' 'old-locale formats: execute native consumer' >&2
        native_result=$(./consumer '${package.specification.buildFeatures.iso8601TimeSeparator}')
        test "$native_result" = old-locale-formats-ok
        printf '%s\n' 'old-locale formats: compile serialized consumer' >&2
        ${microhs}/bin/mhs -a -i -i. -i${modules} -i${microhs}/lib Main -oprogram.comb >&2
        printf '%s\n' 'old-locale formats: execute serialized consumer' >&2
        serialized_result=$(${microhs}/bin/mhseval +RTS -rprogram.comb -RTS '${package.specification.buildFeatures.iso8601TimeSeparator}')
        test "$serialized_result" = old-locale-formats-ok
        printf '%s\n' old-locale-formats-ok
      '';
      expected = "old-locale-formats-ok";
    };
    records = consumer ./records.hs "old-locale-records-ok";
  };
}
