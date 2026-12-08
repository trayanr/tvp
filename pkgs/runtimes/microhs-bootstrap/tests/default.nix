{ package, context, ... }:
let
  tools = package.specification.base.tools;
in
context.mkSuite {
  inherit package;
  tests = {
    language = {
      script = ''
        test "$(${package}/bin/mhs --numeric-version)" = '${package.version}'
        cp ${./language.hs} Main.hs
        cp ${./time.hs} TimeChecks.hs
        cp ${./data.hs} DataChecks.hs
        ${package}/bin/mhs -a -i${package}/cpphscompat Main -olanguage.comb >&2
        test "$(${package}/bin/mhseval +RTS -rlanguage.comb -RTS)" = language-ok
        ${package}/bin/mhs -a -i${package}/cpphscompat -r Main
      '';
      expected = "language-ok";
    };
    native = {
      script = ''
        cp ${./native.hsc} Main.hsc
        ${package}/bin/mhs -a -XCPP -D_GNU_SOURCE -DTVP_ANSWER=42 Main -onative >&2
        ./native
      '';
      expected = "42";
    };
    fixedpoint = {
      tools = [ tools.diffutils ];
      script = ''
        cd ${package}
        ${package}/bin/mhs -a -i -imhs -isrc -ilib MicroHs.Main -o"$TMPDIR/gen3.c" >&2
        ${tools.diffutils}/bin/cmp generated/gen2.c "$TMPDIR/gen3.c"
        printf fixedpoint-ok
      '';
      expected = "fixedpoint-ok";
    };
  };
}
