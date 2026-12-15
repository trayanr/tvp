{
  package,
  context,
  ...
}:
let
  spec = package.specification;
  tools = spec.base.tools;
  happy = "${package}/bin/happy";
  compile = "${tools.coreutils}/bin/timeout --kill-after=5s 120s ${spec.ghc}/bin/ghc +RTS -K50M -RTS --make -v0 -cpp -fglasgow-exts -XFlexibleContexts -hide-all-packages -package base -package array -package containers -package mtl -package ghc-prim -package pretty";
  generated = "${package}/${spec.sourceLayout.generatedParserDirectory}";
  grammars = "${package}/${spec.sourceLayout.grammarDirectory}";
  environment = ''
    export LC_ALL=C LANG=C TZ=UTC0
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
        tools.gnutar
        tools.xz
        tools.gcc
      ];
      script = environment + ''
        case "$(bounded ${happy} --version)" in
          *'Happy Version ${package.version}'*) ;;
          *) exit 1 ;;
        esac
        ${tools.grep}/bin/grep -F 'Happy Version ${package.version}' ${package}/share/man/man1/happy.1 >&2
        for template in ${builtins.concatStringsSep " " spec.buildFeatures.templateFiles}; do
          test -s ${package}/${spec.sourceLayout.templateDirectory}/"$template"
        done
        mkdir -p regen/src
        cp ${grammars}/src/*.ly regen/src/
        # The release archived Happy1.19.0 products. They are provenance only;
        # neither is compiled or treated as a Happy1.19.4 expected output.
        for parser in Parser AttrGrammarParser; do
          ${tools.grep}/bin/grep -F -- '-- parser produced by Happy Version 1.19.0' ${generated}/shipped/"$parser.hs" >&2
        done
        (
          cd regen
          for parser in Parser AttrGrammarParser; do
            ${tools.diffutils}/bin/cmp ${generated}/gen1/"$parser.hs" ${generated}/gen2/"$parser.hs"
            bounded ${happy} -agc "src/$parser.ly" -o"$parser.hs" >&2
            ${tools.diffutils}/bin/cmp "$parser.hs" ${generated}/gen2/"$parser.hs"
          done
        )
        bounded ${happy} --help > help.txt
        for option in --mangle --lr0 --action --goto --lookaheads; do
          ${tools.grep}/bin/grep -F -- "$option" help.txt >&2
        done
        bounded ${happy} --mangle --lr0 --action --goto --lookaheads \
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
            bounded ${happy} $options -iOrdinary.info -mTVP_ -oMain.hs ${./native-parameterized-1.18.4.y} >&2
            test -s Ordinary.info
            ${tools.grep}/bin/grep -q -E '^tvp_[A-Za-z0-9_]+[[:space:]]' Main.hs
            ${tools.grep}/bin/grep -q -E '^(data|newtype|type)[[:space:]]+Tvp_' Main.hs
            ${compile} Main.hs -o ordinary >&2
            bounded ./ordinary >runtime.stdout 2>runtime.log || { cat runtime.log >&2; exit 1; }
            cat runtime.log >&2
            test "$(cat runtime.stdout)" = ordinary-ok || { cat runtime.stdout >&2; exit 1; }
            case "$mode" in
              *debug) ${tools.grep}/bin/grep -F 'shift, enter state ' runtime.log >&2 ;;
            esac
          )
        done
        # A non-monadic grammar owns HappyIdentity. Force its Applicative
        # result: the original 1.19.4 method typechecks but recurses forever.
        for mode in default arrays-coerce; do
          mkdir "identity-$mode"
          (
            cd "identity-$mode"
            case "$mode" in default) options= ;; arrays-coerce) options=-agc ;; esac
            bounded ${happy} $options -oMain.hs ${./native-identity-1.19.4.y} >&2
            ${compile} Main.hs -o identity >&2
            test "$(bounded ./identity)" = happy-identity-applicative-ok
          )
        done
        # These are source-generation checks, not a GHC build. All five
        # GHC7.8.4 release parsers name exactly Happy1.19.4 and must agree.
        mkdir -p ghc-parsers/source
        (
          cd ghc-parsers
          ${tools.gnutar}/bin/tar -xJf ${spec.ghcParserSource} -C source --strip-components=1 \
            ghc-7.8.4/compiler/parser/Parser.y.pp.source ghc-7.8.4/compiler/parser/Parser.hs \
            ghc-7.8.4/compiler/parser/ParserCore.y.source ghc-7.8.4/compiler/parser/ParserCore.hs \
            ghc-7.8.4/compiler/cmm/CmmParse.y.source ghc-7.8.4/compiler/cmm/CmmParse.hs \
            ghc-7.8.4/utils/hpc/HpcParser.y.source ghc-7.8.4/utils/hpc/HpcParser.hs \
            ghc-7.8.4/utils/genprimopcode/Parser.y.source ghc-7.8.4/utils/genprimopcode/Parser.hs
          cat > parsers.tsv <<'PARSERS'
        compiler/parser/Parser.y.pp compiler/parser/Parser.hs
        compiler/parser/ParserCore.y compiler/parser/ParserCore.hs
        compiler/cmm/CmmParse.y compiler/cmm/CmmParse.hs
        utils/hpc/HpcParser.y utils/hpc/HpcParser.hs
        utils/genprimopcode/Parser.y utils/genprimopcode/Parser.hs
        PARSERS
          while read -r grammar generated; do
            mkdir -p "regenerated/$(dirname "$grammar")" "expected/$(dirname "$generated")"
            cp "source/$grammar.source" "regenerated/$grammar"
            cp "source/$generated" "expected/$generated"
            ${tools.grep}/bin/grep -F -- '-- parser produced by Happy Version 1.19.4' "expected/$generated" >&2
          done < parsers.tsv
          (
            cd regenerated
            # The only CPP facts in this authored grammar are its three
            # source-location macros. No generated target headers are invented.
            ${tools.gcc}/bin/gcc -E -undef -traditional -P -x c \
              compiler/parser/Parser.y.pp > compiler/parser/Parser.y
            normalize() {
              ${tools.grep}/bin/grep -v -E \
                -e '^[[:space:]]*$' \
                -e '^\{-# LINE [0-9]+ "[^"]*" #-\}$' \
                -e '^# [0-9]+ "[^"]*"( [0-9]+)*$' "$1"
            }
            count=0
            while read -r grammar generated; do
              case "$grammar" in *.y.pp) grammar=''${grammar%.pp} ;; esac
              bounded ${happy} -agc --strict "$grammar" -o"$generated" >&2
              normalize "$generated" > regenerated.norm
              normalize "../expected/$generated" > shipped.norm
              ${tools.diffutils}/bin/diff -u shipped.norm regenerated.norm >&2
              printf 'Happy1.19.4 strict source agreement: %s\n' "$generated" >&2
              count=$((count + 1))
            done < ../parsers.tsv
            test "$count" = 5
          )
          printf '%s\n' happy-native-ghc78-parsers-ok >&2
        )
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
            bounded ${happy} "$options" -oAmbiguous.hs "../$grammar" >&2
            test -s Ambiguous.hs
            test -s AmbiguousData.hs
            ${tools.grep}/bin/grep -F TVP_HAPPY_GLR_HEADER AmbiguousData.hs >&2
            cp ${./glr-main.hs} Main.hs
            ${compile} $compileFlags Main.hs -o glr >&2
            bounded ./glr >runtime.stdout 2>runtime.log || { cat runtime.log >&2; exit 1; }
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
            bounded ${happy} $options -oMain.hs ${./attributes.y} >&2
            ${compile} Main.hs -o attributes >&2
            test "$(bounded ./attributes)" = happy-attributes-ok
          )
        done
        printf '%s\n' happy-native-attributes-ok
      '';
      expected = "happy-native-attributes-ok";
    };
  };
}
