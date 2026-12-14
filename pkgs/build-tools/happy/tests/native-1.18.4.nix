{
  package,
  context,
  comparisonPatch ? ./parser-eof-1.18.4.patch,
  additionalOrdinary ? "",
  additionalTools ? [ ],
  ...
}:
let
  spec = package.specification;
  tools = spec.base.tools;
  happy = "${package}/bin/happy";
  compile = "${spec.ghc}/bin/ghc +RTS -K50M -RTS --make -v0 -cpp -fglasgow-exts -package haskell98 -package mtl";
  generated = "${package}/${spec.sourceLayout.generatedParserDirectory}";
  grammars = "${package}/${spec.sourceLayout.grammarDirectory}";
  environment = ''
    export LC_ALL=C LANG=C TZ=UTC0
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    ordinary = {
      tools = [
        tools.diffutils
        tools.grep
        tools.patch
      ] ++ additionalTools;
      script = environment + ''
        case "$(${happy} --version)" in
          *'Happy Version ${package.version}'*) ;;
          *) exit 1 ;;
        esac
        ${tools.grep}/bin/grep -F 'Happy Version ${package.version}' ${package}/share/man/man1/happy.1 >&2
        for template in ${builtins.concatStringsSep " " spec.buildFeatures.templateFiles}; do
          test -s ${package}/${spec.sourceLayout.templateDirectory}/"$template"
        done
        mkdir -p regen/src regen/expected
        cp ${grammars}/src/*.ly regen/src/
        cp ${generated}/shipped/*.hs regen/expected/
        (
          cd regen/expected
          ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${comparisonPatch} > comparison-patch.log 2>&1 || { cat comparison-patch.log >&2; exit 1; }
          cat comparison-patch.log >&2
          if ${tools.grep}/bin/grep -E 'fuzz|offset' comparison-patch.log; then exit 1; fi
        )
        (
          cd regen
          normalize() {
            ${tools.grep}/bin/grep -v -E \
              -e '^[[:space:]]*$' \
              -e '^\{-# LINE [0-9]+ "[^"]*" #-\}$' \
              -e '^# [0-9]+ "[^"]*"( [0-9]+)*$' "$1"
          }
          for parser in Parser AttrGrammarParser; do
            ${tools.diffutils}/bin/cmp ${generated}/gen1/"$parser.hs" ${generated}/gen2/"$parser.hs"
            ${happy} -agc "src/$parser.ly" -o"$parser.hs" >&2
            ${tools.diffutils}/bin/cmp "$parser.hs" ${generated}/gen2/"$parser.hs"
            normalize "$parser.hs" > native.norm
            normalize "expected/$parser.hs" > shipped.norm
            ${tools.diffutils}/bin/cmp native.norm shipped.norm
          done
        )
        ${happy} --help > help.txt
        for option in --mangle --lr0 --action --goto --lookaheads; do
          ${tools.grep}/bin/grep -F -- "$option" help.txt >&2
        done
        ${happy} --mangle --lr0 --action --goto --lookaheads \
          -oDeveloper.hs ${./native-parameterized-1.18.4.y} > diagnostics.log
        test -s diagnostics.log
        test -s Developer.hs
        for mode in default arrays strict debug ghc ghc-coerce arrays-ghc arrays-coerce ghc-debug coerce-debug; do
          mkdir "$mode"
          (
            cd "$mode"
            case "$mode" in
              default) options= ;;
              arrays) options=-a ;;
              strict) options=-as ;;
              debug) options=-ad ;;
              ghc) options=-g ;;
              ghc-coerce) options=-gc ;;
              arrays-ghc) options=-ag ;;
              arrays-coerce) options=-agc ;;
              ghc-debug) options=-agd ;;
              coerce-debug) options=-agcd ;;
            esac
            printf '%s\n' "happy: native parameterized ordinary $mode" >&2
            ${happy} $options -iOrdinary.info -mTVP_ -oMain.hs ${./native-parameterized-1.18.4.y} >&2
            test -s Ordinary.info
            ${tools.grep}/bin/grep -q -E '^tvp_[A-Za-z0-9_]+[[:space:]]' Main.hs
            ${tools.grep}/bin/grep -q -E '^(data|newtype|type)[[:space:]]+Tvp_' Main.hs
            ${compile} Main.hs -o ordinary >&2
            ./ordinary >runtime.stdout 2>runtime.log || { cat runtime.log >&2; exit 1; }
            cat runtime.log >&2
            test "$(cat runtime.stdout)" = ordinary-ok || { cat runtime.stdout >&2; exit 1; }
            case "$mode" in
              *debug) ${tools.grep}/bin/grep -F 'shift, enter state ' runtime.log >&2 ;;
            esac
          )
        done
        printf '%s\n' happy-native-ordinary-ok
      '' + additionalOrdinary;
      expected = "happy-native-ordinary-ok";
    };
    glr = {
      tools = [ tools.grep ];
      script = environment + ''
        printf '{\n-- TVP_HAPPY_GLR_HEADER\n}\n' > header.y
        cat header.y ${./ambiguous.y} > Ambiguous.y
        cat header.y ${./ambiguous-label.y} > Labels.y
        for mode in tree filtered labels debug ghc-debug; do
          mkdir "$mode"
          (
            cd "$mode"
            case "$mode" in
              tree) options=-lk; grammar=Ambiguous.y; compileFlags= ;;
              filtered) options=-lkf; grammar=Ambiguous.y; compileFlags= ;;
              labels) options=-l; grammar=Labels.y; compileFlags=-DTVP_GLR_LABEL ;;
              debug) options=-alkd; grammar=Ambiguous.y; compileFlags= ;;
              ghc-debug) options=-algkd; grammar=Ambiguous.y; compileFlags= ;;
            esac
            printf '%s\n' "happy: native GLR $mode" >&2
            ${happy} "$options" -oAmbiguous.hs "../$grammar" >&2
            test -s Ambiguous.hs
            test -s AmbiguousData.hs
            ${tools.grep}/bin/grep -F TVP_HAPPY_GLR_HEADER AmbiguousData.hs >&2
            cp ${./glr-main.hs} Main.hs
            ${compile} $compileFlags Main.hs -o glr >&2
            ./glr >runtime.stdout 2>runtime.log || { cat runtime.log >&2; exit 1; }
            cat runtime.log >&2
            test "$(cat runtime.stdout)" = happy-glr-ok || { cat runtime.stdout >&2; exit 1; }
            case "$mode" in
              *debug) ${tools.grep}/bin/grep -F 'Stacks after R*/S pass' runtime.log >&2 ;;
            esac
          )
        done
        printf '%s\n' happy-native-glr-ok
      '';
      expected = "happy-native-glr-ok";
    };
    attributes = {
      script = environment + ''
        for mode in default arrays coerce; do
          mkdir "$mode"
          (
            cd "$mode"
            case "$mode" in default) options= ;; arrays) options=-a ;; coerce) options=-agc ;; esac
            printf '%s\n' "happy: native attributes $mode" >&2
            ${happy} $options -oMain.hs ${./attributes.y} >&2
            ${compile} Main.hs -o attributes >&2
            test "$(./attributes)" = happy-attributes-ok
          )
        done
        printf '%s\n' happy-native-attributes-ok
      '';
      expected = "happy-native-attributes-ok";
    };
  };
}
