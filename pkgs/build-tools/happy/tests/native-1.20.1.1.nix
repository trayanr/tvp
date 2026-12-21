{
  package,
  context,
  ...
}:
let
  spec = package.specification;
  tools = spec.base.tools;
  happy = "${package}/bin/happy";
  fixtures = "${package}/share/doc/happy/tests";
  generated = "${package}/${spec.sourceLayout.generatedParserDirectory}";
  grammars = "${package}/${spec.sourceLayout.grammarDirectory}";
  templates = "${package}/${spec.sourceLayout.templateDirectory}";
  compile = "bounded ${spec.ghc}/bin/ghc --make -v0 -cpp -fglasgow-exts -XFlexibleContexts -no-user-package-db -hide-all-packages -package base -package array -package containers -package mtl -package ghc-prim -package pretty";
  environment = ''
    export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
    mkdir -p "$HOME" "$TMPDIR"
    unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH happy_datadir
    bounded() { ${tools.coreutils}/bin/timeout --kill-after=5s 120s "$@"; }
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    ordinary = {
      tools = [
        tools.diffutils
        tools.grep
      ];
      script = environment + ''
        case "$(bounded ${happy} --version)" in
          *'Happy Version ${package.version}'*) ;;
          *) exit 1 ;;
        esac
        grep -F 'Happy Version ${package.version}' ${package}/share/man/man1/happy.1 >&2
        for template in ${builtins.concatStringsSep " " spec.buildFeatures.templateFiles}; do
          test -s ${templates}/"$template"
        done
        mkdir -p src custom-templates
        cp ${grammars}/src/*.ly src/
        cp ${templates}/HappyTemplate* custom-templates/
        for parser in Parser AttrGrammarParser; do
          cmp ${generated}/gen1/"$parser.hs" ${generated}/gen2/"$parser.hs"
          grep -F -- '-- parser produced by Happy Version 1.20.0' ${generated}/shipped/"$parser.hs" >&2
          bounded ${happy} -agc --template=custom-templates "src/$parser.ly" -o"$parser.hs" >&2
          cmp "$parser.hs" ${generated}/gen2/"$parser.hs"
        done
        bounded ${happy} --mangle --lr0 --action --goto --lookaheads \
          --pretty=Grammar.pretty -oDeveloper.hs ${./native-parameterized-1.18.4.y} > diagnostics.log
        test -s diagnostics.log
        test -s Developer.hs
        grep -F 'separated(item, comma)' Grammar.pretty >&2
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
            bounded ${happy} $options -iShift.info -oMain.hs ${fixtures}/shift01.y >&2
            test -s Shift.info
            ${compile} Main.hs -o shift >&2
            bounded ./shift 2> runtime.log
            case "$mode" in *debug) grep -F 'shift, enter state ' runtime.log >&2 ;; esac
          )
        done
        printf '%s\n' happy-native-ordinary-ok
      '';
      expected = "happy-native-ordinary-ok";
    };
    glr = {
      tools = [ tools.grep ];
      script = environment + ''
        printf '{\n-- TVP_HAPPY_GLR_HEADER\n}\n' > header.y
        cat header.y ${./ambiguous.y} > Ambiguous.y
        cat header.y ${./ambiguous-label.y} > Labels.y
        for mode in tree filtered labels debug ghc-tree ghc-filtered ghc-labels ghc-debug; do
          mkdir "$mode"
          (
            cd "$mode"
            case "$mode" in
              tree) options=-lk; grammar=Ambiguous.y; compileFlags= ;;
              filtered) options=-lkf; grammar=Ambiguous.y; compileFlags= ;;
              labels) options=-l; grammar=Labels.y; compileFlags=-DTVP_GLR_LABEL ;;
              debug) options=-alkd; grammar=Ambiguous.y; compileFlags= ;;
              ghc-tree) options=-algk; grammar=Ambiguous.y; compileFlags= ;;
              ghc-filtered) options=-algkf; grammar=Ambiguous.y; compileFlags= ;;
              ghc-labels) options=-alg; grammar=Labels.y; compileFlags=-DTVP_GLR_LABEL ;;
              ghc-debug) options=-algkd; grammar=Ambiguous.y; compileFlags= ;;
            esac
            bounded ${happy} "$options" -oAmbiguous.hs "../$grammar" >&2
            grep -F TVP_HAPPY_GLR_HEADER AmbiguousData.hs >&2
            cp ${./glr-main.hs} Main.hs
            ${compile} $compileFlags Main.hs -o glr >&2
            bounded ./glr > runtime.stdout 2> runtime.log || { cat runtime.log >&2; exit 1; }
            test "$(cat runtime.stdout)" = happy-glr-ok
            case "$mode" in *debug) grep -F 'Stacks after R*/S pass' runtime.log >&2 ;; esac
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
            bounded ${happy} $options -oMain.hs ${./attributes.y} >&2
            ${compile} Main.hs -o attributes >&2
            test "$(bounded ./attributes)" = happy-attributes-ok
          )
        done
        for feature in typeclass_monad_lexer rank2; do
          mkdir "$feature"
          (
            cd "$feature"
            bounded ${happy} --strict -agc -oMain.hs "${fixtures}/$feature.y" >&2
            ${compile} Main.hs -o feature >&2
            case "$feature" in
              typeclass_monad_lexer) test "$(bounded ./feature)" = '"Test works\n"' ;;
              rank2) test "$(bounded ./feature)" = '(5,5.0,True)' ;;
            esac
          )
        done
        printf '%s\n' happy-native-attributes-ok
      '';
      expected = "happy-native-attributes-ok";
    };
  };
}
