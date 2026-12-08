{ package, context, ... }:
let
  tools = package.specification.base.tools;
in
context.mkSuite {
  inherit package;
  tests = {
    language = {
      script = ''
        printf '%s\n' 'microhs language: installed version' >&2
        test "$(${package}/bin/mhs --numeric-version)" = '${package.version}'
        cp ${./language.hs} Main.hs
        cp ${./time.hs} TimeChecks.hs
        cp ${./data.hs} DataChecks.hs
        cp ${./tuple.hs} TupleChecks.hs
        printf '%s\n' 'microhs language: compile combinator image' >&2
        ${package}/bin/mhs -a -i${package}/cpphscompat Main -olanguage.comb >&2
        printf '%s\n' 'microhs language: execute serialized image' >&2
        test "$(${package}/bin/mhseval +RTS -rlanguage.comb -RTS)" = language-ok
        printf '%s\n' 'microhs language: execute compiler runner' >&2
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
