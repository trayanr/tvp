{ package, context, ... }:
let
  tools = package.specification.base.tools;
  profile = package.specification.buildFeatures.profile;
  native =
    if profile == "native-microhs-source-modules" then
      true
    else if profile == "hugs-source-modules-int32" then
      false
    else
      throw "old-time tests: unsupported source profile ${profile}";
  run = if native then "./consumer" else "${package}/bin/runhugs-old-time Main.hs";
  compile =
    fixture:
    ''
      export LANG=C.UTF-8
      cp ${fixture} Main.hs
    ''
    + (
      if native then
        ''
          printf '%s\n' 'old-time: compile installed native source provider' >&2
          ${package}/bin/mhs-old-time -a Main -oconsumer >&2
        ''
      else
        ''
          printf '%s\n' 'old-time: use the installed Hugs source provider and Int32 ABI' >&2
        ''
    );
in
context.mkSuite {
  inherit package;
  tests = {
    calendar = {
      tools = if native then [ tools.python ] else [ ];
      script =
        compile (if native then ./calendar.hs else ./hugs-calendar.hs)
        + (
          if native then
            ''
              ${tools.python}/bin/python3 -B - '${package}/share/old-time-bootstrap/native-abi.json' <<'PY'
              import json
              import sys
              with open(sys.argv[1]) as source:
                  facts = json.load(source)
              assert facts['nativeTimeRepresentation'] == 'signed-lp64'
              assert facts['time_tBytes'] == facts['intptrBytes'] == facts['longBytes'] == facts['susecondsBytes'] == 8
              PY
            ''
          else
            ""
        )
        + ''
          printf '%s\n' 'old-time calendar: UTC and real POSIX timezone processes' >&2
          result=$(TZ=UTC0 ${run} 0)
          test "$result" = old-time-calendar-ok
          result=$(TZ=TVP-3 ${run} 10800)
          test "$result" = old-time-calendar-ok
          result=$(TZ=TVP5 ${run} -18000)
          test "$result" = old-time-calendar-ok
          result=$(TZ=TVP-14 ${run} 50400)
          test "$result" = old-time-calendar-ok
          printf '%s\n' old-time-calendar-ok
        '';
      expected = "old-time-calendar-ok";
    };
    arithmetic = {
      script = compile ./arithmetic.hs + ''
        printf '%s\n' 'old-time arithmetic: UTC and non-UTC arithmetic' >&2
        result=$(TZ=UTC0 ${run})
        test "$result" = old-time-arithmetic-ok
        result=$(TZ=TVP-3 ${run})
        test "$result" = old-time-arithmetic-ok
        printf '%s\n' old-time-arithmetic-ok
      '';
      expected = "old-time-arithmetic-ok";
    };
    clock-format = {
      script = compile ./clock-format.hs + ''
        printf '%s\n' 'old-time clock-format: public formatting and independent wall-clock bounds' >&2
        before=$(${tools.coreutils}/bin/date +%s)
        result=$(TZ=UTC0 ${run})
        after=$(${tools.coreutils}/bin/date +%s)
        if ! [[ "$result" =~ ^(-?[0-9]+)\ ([0-9]+)$ ]]; then
          printf '%s\n' "unexpected getClockTime result: $result" >&2
          exit 1
        fi
        seconds=''${BASH_REMATCH[1]}
        picoseconds=''${BASH_REMATCH[2]}
        test "$seconds" -ge "$before"
        test "$seconds" -le "$after"
        test "$picoseconds" -ge 0
        test "$picoseconds" -lt 1000000000000
        printf '%s\n' old-time-clock-format-ok
      '';
      expected = "old-time-clock-format-ok";
    };
  };
}
