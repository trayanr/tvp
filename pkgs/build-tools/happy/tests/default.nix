{ package, context, ... }:
let
  dependencies = package.tvp.declaredDependencies;
  microhs = dependencies.microhs;
  tools = package.specification.base.tools;
  modulePath = provider: "${provider}/${provider.specification.sourceLayout.moduleDirectory}";
  transformers = dependencies.mtl.tvp.declaredDependencies.transformers;
  moduleFlags = builtins.concatStringsSep " " (
    map (provider: "-i${modulePath provider}") [
      dependencies.array
      dependencies.containers
      dependencies.mtl
      transformers
      dependencies.pretty
    ]
  );
  compile = "MHSCPPHS=${dependencies.cpphs}/bin/cpphs ${microhs}/bin/mhs -a -XCPP -i -i. ${moduleFlags} -i${microhs}/lib";
  happy = "${package}/bin/happy";
  templates = "${package}/${package.specification.sourceLayout.templateDirectory}";
  grammars = "${package}/${package.specification.sourceLayout.grammarDirectory}";
  generatedParsers = "${package}/${package.specification.sourceLayout.generatedParserDirectory}";
  oracleBootstrap = package.specification.buildFeatures.oracleBootstrap;
  parserGrammar = if oracleBootstrap then "Parser/Bootstrapped.ly" else "Parser.ly";
  parserGenerated = if oracleBootstrap then "Parser/Bootstrapped.hs" else "Parser.hs";
  diagnosticPrefix = if oracleBootstrap then "ddump-" else "";
  diagnosticFlags = builtins.concatStringsSep " " (
    map (option: "--${diagnosticPrefix}${option}") [
      "mangle"
      "lr0"
      "action"
      "goto"
      "lookaheads"
    ]
  );
  templateFiles = builtins.concatStringsSep " " package.specification.buildFeatures.templateFiles;
  expectedSourcePaths = builtins.concatStringsSep "\n" (
    map modulePath [
      dependencies.array
      dependencies.containers
      dependencies.mtl
      transformers
      dependencies.pretty
    ]
    ++ [ "${microhs}/lib" ]
  );
  consumerTools = [ microhs ];
  glrHeader = if oracleBootstrap then ./glr-header-module.y else ./glr-header.y;
in
context.mkSuite {
  inherit package;
  tests = {
    ordinary = {
      tools = consumerTools ++ [ tools.diffutils ];
      script = ''
        test "$(cat ${package}/${package.specification.sourceLayout.dependencyPaths})" = '${expectedSourcePaths}'
        test -s ${package}/share/man/man1/happy.1
        case "$(cat ${package}/share/man/man1/happy.1)" in
          *'${package.version}'*) ;;
          *) printf '%s\n' 'installed manual version mismatch' >&2; exit 1 ;;
        esac
        case "$(${happy} --version)" in
          *'${package.version}'*) ;;
          *) printf '%s\n' 'installed Happy version mismatch' >&2; exit 1 ;;
        esac
        ${happy} --help > help.txt
        case "$(cat help.txt)" in
          *'--glr'*) ;;
          *) printf '%s\n' 'installed Happy help omits GLR' >&2; exit 1 ;;
        esac
        for template in ${templateFiles}; do
          test -s '${templates}'/"$template"
        done
        printf '%s\n' 'happy: regenerate installed parser sources' >&2
        mkdir -p regen/compiler-raw/Parser
        cp -r '${grammars}'/. regen/
        (
          cd regen
          ${happy} -t'${templates}' -ocompiler-raw/${parserGenerated} src/${parserGrammar} >&2
          ${happy} -t'${templates}' -ocompiler-raw/AttrGrammarParser.hs src/AttrGrammarParser.ly >&2
          ${tools.diffutils}/bin/cmp compiler-raw/${parserGenerated} '${generatedParsers}'/compiler-raw/${parserGenerated}
          ${tools.diffutils}/bin/cmp compiler-raw/AttrGrammarParser.hs '${generatedParsers}'/compiler-raw/AttrGrammarParser.hs
        )
        cp ${./ordinary.y} Ordinary.y
        for option in ${diagnosticFlags}; do
          case "$(cat help.txt)" in
            *"$option"*) ;;
            *) printf '%s\n' "installed Happy help omits $option" >&2; exit 1 ;;
          esac
        done
        printf '%s\n' 'happy: exercise developer diagnostics' >&2
        ${happy} ${diagnosticFlags} -oDeveloper.hs Ordinary.y > diagnostics.log
        test -s diagnostics.log
        test -s Developer.hs
        ${
          if oracleBootstrap then
            ""
          else
            ''
              cp ${./error-parser.y} error-parser.y
              cp ${./error-lexer.y} error-lexer.y
              cp ${./error-attributes.y} error-attributes.y
              for failure in parser lexer attributes; do
                case "$failure" in
                  parser) diagnostic='4: Parse error' ;;
                  lexer) diagnostic='1: unrecognised directive: %tvpinvalid' ;;
                  attributes) diagnostic='error in attribute grammar rules: Parse error' ;;
                esac
                printf '%s\n' "happy: reject invalid $failure input with its original diagnostic" >&2
                if ${happy} -oRejected.hs "error-$failure.y" >rejected.stdout 2>rejected.stderr; then
                  printf '%s\n' "accepted invalid $failure input" >&2
                  exit 1
                fi
                case "$(cat rejected.stderr)" in
                  *"$diagnostic"*) ;;
                  *) cat rejected.stderr >&2; exit 1 ;;
                esac
              done
            ''
        }
        for mode in default arrays strict debug; do
          case "$mode" in
            default) options= ;;
            arrays) options=-a ;;
            strict) options=-as ;;
            debug) options=-ad ;;
          esac
          printf '%s\n' "happy: generate ordinary $mode parser" >&2
          ${happy} $options -iOrdinary.info -oMain.hs Ordinary.y >&2
          test -s Ordinary.info
          printf '%s\n' "happy: compile ordinary $mode consumer" >&2
          ${compile} Main -oordinary >&2
          test "$(./ordinary)" = happy-ordinary-ok
        done
        # GHC primitive/coercion targets are emitted and retained. Their
        # execution needs the later native GHC profile, not a fake GHC macro.
        for options in -g -gc -ag -agc -agd -agcd; do
          ${happy} "$options" -mTVP_ -t'${templates}' -oGhcTarget.hs Ordinary.y >&2
          test -s GhcTarget.hs
          case "$(cat GhcTarget.hs)" in
            *'tvp_'*) ;;
            *) printf '%s\n' 'custom parser value prefix was not emitted' >&2; exit 1 ;;
          esac
          case "$(cat GhcTarget.hs)" in
            *'Tvp_'*) ;;
            *) printf '%s\n' 'custom parser constructor prefix was not emitted' >&2; exit 1 ;;
          esac
        done
        ${
          if package.specification.buildFeatures.prettyPrint then
            ''
              ${happy} -pOrdinary.grammar -oPrettyTarget.hs Ordinary.y >&2
              test -s Ordinary.grammar
            ''
          else
            ""
        }
        printf '%s\n' happy-ordinary-ok
      '';
      expected = "happy-ordinary-ok";
    };
    glr = {
      tools = consumerTools;
      script = ''
        cat ${glrHeader} ${./ambiguous.y} > Ambiguous.y
        cat ${glrHeader} ${./ambiguous-label.y} > Labels.y
        for mode in tree filtered labels debug; do
          mkdir "$mode"
          (
            cd "$mode"
            case "$mode" in
              tree) options=-lk; grammar=Ambiguous.y; compileFlags= ;;
              filtered) options=-lkf; grammar=Ambiguous.y; compileFlags= ;;
              labels) options=-l; grammar=Labels.y; compileFlags=-DTVP_GLR_LABEL ;;
              debug) options=-alkd; grammar=Ambiguous.y; compileFlags= ;;
            esac
            printf '%s\n' "happy: generate GLR $mode parser" >&2
            ${happy} "$options" -oAmbiguous.hs "../$grammar" >&2
            test -s Ambiguous.hs
            test -s AmbiguousData.hs
            case "$(cat AmbiguousData.hs)" in
              *'{-# LANGUAGE CPP #-}'*) ;;
              *) printf '%s\n' 'GLR lost its header pragma' >&2; exit 1 ;;
            esac
            case "$(cat AmbiguousData.hs)" in
              *'TVP_HAPPY_GLR_HEADER'*) ;;
              *) printf '%s\n' 'GLR lost its non-pragma header text' >&2; exit 1 ;;
            esac
            cp ${./glr-main.hs} Main.hs
            printf '%s\n' "happy: compile GLR $mode consumer" >&2
            ${compile} $compileFlags Main -oglr >&2
            if test "$mode" = debug; then
              test "$(./glr 2>debug.log)" = happy-glr-ok
              case "$(cat debug.log)" in
                *'Stacks after R*/S pass'*) ;;
                *) cat debug.log >&2; printf '%s\n' 'debug GLR emitted no trace' >&2; exit 1 ;;
              esac
              cat debug.log >&2
            else
              test "$(./glr)" = happy-glr-ok
            fi
          )
        done
        printf '%s\n' happy-glr-ok
      '';
      expected = "happy-glr-ok";
    };
    attributes = {
      tools = consumerTools;
      script = ''
        cp ${./attributes.y} Attributes.y
        for mode in default arrays; do
          case "$mode" in default) options= ;; arrays) options=-a ;; esac
          printf '%s\n' "happy: generate $mode attribute grammar" >&2
          ${happy} $options -oMain.hs Attributes.y >&2
          printf '%s\n' "happy: compile $mode attribute consumer" >&2
          ${compile} Main -oattributes >&2
          test "$(./attributes)" = happy-attributes-ok
        done
        printf '%s\n' happy-attributes-ok
      '';
      expected = "happy-attributes-ok";
    };
  };
}
