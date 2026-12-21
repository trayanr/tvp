{ package, context, ... }:
let
  dependencies = package.tvp.declaredDependencies;
  ghc = dependencies.ghc;
  tools = package.specification.base.tools;
  alex = "${package}/bin/alex";
  templates = "${package}/${package.specification.sourceLayout.templateDirectory}";
  grammars = "${package}/${package.specification.sourceLayout.grammarDirectory}";
  generated = "${package}/${package.specification.sourceLayout.generatedScannerDirectory}";
  compile = "${ghc}/bin/ghc +RTS -K50M -RTS --make -v0 -XBangPatterns -package bytestring";
  pure = ''
    export LC_ALL=C LANG=C TZ=UTC0
    export HOME="$PWD/home"
    mkdir -p "$HOME"
    unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS
    bounded() { ${tools.coreutils}/bin/timeout --kill-after=5s 120s "$@"; }
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    wrappers = {
      tools = [
        ghc
        tools.python
      ];
      script = pure + ''
        ${tools.python}/bin/python3 -B ${./wrappers.py} ${../gscan.x}
        while read -r module; do
          flags=()
          if test "$module" = Latin1; then flags=(--latin1); fi
          bounded ${alex} -g "''${flags[@]}" -o "$module.hs" "$module.x" >&2
        done < modules.txt
        ${compile} Main.hs -o wrappers >&2
        bounded ./wrappers
      '';
      expected = "alex-wrappers-ok";
    };
    generator = {
      tools = [
        ghc
        tools.python
        tools.diffutils
        tools.grep
      ];
      script = pure + ''
        test "$(${alex} --version)" = 'Alex version ${package.version}, (c) 2003 Chris Dornan and Simon Marlow'
        ${alex} --help > help.txt
        for option in --outfile --info --template --ghc --debug --latin1 --help --version; do
          ${tools.grep}/bin/grep -F -- "$option" help.txt >&2
        done
        test -s ${package}/share/man/man1/alex.1
        case "$(cat ${package}/share/man/man1/alex.1)" in
          *'@DATADIR@'*|*'@DOCDIR@'*|*'@VERSION@'*) exit 1 ;;
        esac
        for name in ${builtins.concatStringsSep " " package.specification.buildFeatures.templateFiles}; do
          test -s '${templates}'/"$name"
        done
        mkdir grammar
        cp '${grammars}'/Scan.x grammar/Scan.x
        bounded ${alex} -g -o Scan.hs grammar/Scan.x
        cmp Scan.hs '${generated}'/gen2/Scan.hs
        cmp '${generated}'/gen1/Scan.hs '${generated}'/gen2/Scan.hs
        ${tools.python}/bin/python3 -B ${./compare-generated.py} \
          '${generated}'/shipped/Scan-dist.hs Scan.hs
        cp ${../basic.x} Basic.x
        bounded ${alex} --info=Basic.info -o Plain.hs Basic.x
        bounded ${alex} -g -o Packed.hs Basic.x
        test -s Basic.info
        ${tools.python}/bin/python3 -B ${../compare-tables.py} Plain.hs Packed.hs
        cp ${../generator-main.hs} Main.hs
        for mode in portable portable-debug ghc ghc-debug; do
          flags=()
          case "$mode" in
            portable-debug) flags=(--debug) ;;
            ghc) flags=(--ghc) ;;
            ghc-debug) flags=(--ghc --debug) ;;
          esac
          bounded ${alex} "''${flags[@]}" -o Basic.hs Basic.x
          mkdir "obj-$mode"
          ${compile} -fforce-recomp -odir "obj-$mode" -hidir "obj-$mode" Main.hs -o "generator-$mode" >&2
          test "$(bounded ./generator-"$mode" 2>debug.log)" = alex-generator-ok
          case "$mode" in
            *debug) case "$(cat debug.log)" in
              *'State:'*'Accept.'*'End of input.'*) ;;
              *) cat debug.log >&2; exit 1 ;;
            esac ;;
          esac
        done
        mkdir custom-templates
        cp '${templates}'/Alex* custom-templates/
        chmod u+w custom-templates/AlexWrapper-basic
        printf '%s\n' '-- TVP explicit template directory was used' >> custom-templates/AlexWrapper-basic
        bounded ${alex} --template="$PWD/custom-templates" -o Custom.hs Basic.x
        alex_datadir="$PWD/custom-templates" bounded ${alex} -o Environment.hs Basic.x
        for output in Custom.hs Environment.hs; do
          ${tools.grep}/bin/grep -F -- '-- TVP explicit template directory was used' "$output" >&2
        done
        cp ${../error-grammar.x} Bad.x
        if bounded ${alex} -o Rejected.hs Bad.x >rejected.stdout 2>rejected.stderr; then exit 1; fi
        case "$(cat rejected.stderr)" in *'Bad.x:'*'lexical error in code fragment at end of file'*) ;; *) cat rejected.stderr >&2; exit 1 ;; esac
        printf '%s\n' alex-generator-ok
      '';
      expected = "alex-generator-ok";
    };
    ghc-lexers = {
      tools = [
        ghc
        tools.python
      ];
      script = pure + ''
        cp ${./ghc-shaped.x} GhcShape.x
        for mode in portable ghc; do
          flags=()
          if test "$mode" = ghc; then flags=(--ghc); fi
          bounded ${alex} "''${flags[@]}" -o Main.hs GhcShape.x
          mkdir "obj-$mode"
          ${compile} -fforce-recomp -odir "obj-$mode" -hidir "obj-$mode" Main.hs -o "shape-$mode" >&2
          test "$(bounded ./shape-"$mode")" = alex-ghc-lexer-ok
        done
        # All three authored products are unconditional source comparisons;
        # only blank lines and source-position pragmas are normalized.
        ${tools.python}/bin/python3 -B ${./ghc-lexers.py} ${package.specification.ghcLexerSource} ${alex}
      '';
      expected = "alex-ghc784-lexers-ok";
    };
  };
}
