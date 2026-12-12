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
          printf '%s\n' "alex: generate $module wrapper consumer" >&2
          ${alex} -g -o "$module.hs" "$module.x" >&2
        done < modules.txt
        ${compile} Main.hs -o wrappers >&2
        ./wrappers
      '';
      expected = "alex-wrappers-ok";
    };
    generator = {
      tools = [
        ghc
        tools.python
        tools.diffutils
      ];
      script = pure + ''
        case "$(${alex} --version)" in *'Alex version ${package.version}'*) ;; *) exit 1 ;; esac
        ${alex} --help > help.txt
        for option in --outfile --info --template --ghc --debug --help --version; do
          case "$(cat help.txt)" in *"$option"*) ;; *) exit 1 ;; esac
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
        ${alex} -g -o Scan.hs grammar/Scan.x
        cmp Scan.hs '${generated}'/gen2/Scan.hs
        cmp '${generated}'/gen1/Scan.hs '${generated}'/gen2/Scan.hs
        cp ${../basic.x} Basic.x
        ${alex} --info=Basic.info -o Plain.hs Basic.x
        ${alex} -g -o Packed.hs Basic.x
        test -s Basic.info
        ${tools.python}/bin/python3 -B ${../compare-tables.py} Plain.hs Packed.hs
        ${alex} --debug -o Basic.hs Basic.x
        ${alex} -g --debug -o PackedDebug.hs Basic.x
        ${tools.python}/bin/python3 -B ${../compare-tables.py} Basic.hs PackedDebug.hs
        cp ${../generator-main.hs} Main.hs
        for mode in portable portable-debug ghc ghc-debug; do
          flags=()
          case "$mode" in
            portable-debug) flags=(--debug) ;;
            ghc) flags=(--ghc) ;;
            ghc-debug) flags=(--ghc --debug) ;;
          esac
          ${alex} "''${flags[@]}" -o Basic.hs Basic.x
          mkdir "obj-$mode"
          ${compile} -fforce-recomp -odir "obj-$mode" -hidir "obj-$mode" Main.hs -o "generator-$mode" >&2
          test "$(./generator-"$mode" 2>debug.log)" = alex-generator-ok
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
        ${alex} --template="$PWD/custom-templates" -o Custom.hs Basic.x
        alex_datadir="$PWD/custom-templates" ${alex} -o Environment.hs Basic.x
        for output in Custom.hs Environment.hs; do
          case "$(cat "$output")" in *'-- TVP explicit template directory was used'*) ;; *) exit 1 ;; esac
        done
        cp ${../error-grammar.x} Bad.x
        if ${alex} -o Rejected.hs Bad.x >rejected.stdout 2>rejected.stderr; then exit 1; fi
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
        cp ${../ghc-shaped.x} GhcShape.x
        for mode in portable ghc; do
          flags=()
          if test "$mode" = ghc; then flags=(--ghc); fi
          ${alex} "''${flags[@]}" -o Main.hs GhcShape.x
          mkdir "obj-$mode"
          ${compile} -fforce-recomp -odir "obj-$mode" -hidir "obj-$mode" Main.hs -o "shape-$mode" >&2
          test "$(./shape-"$mode")" = alex-ghc-lexer-ok
        done
        ${tools.python}/bin/python3 -B ${./ghc-lexers.py} ${package.specification.ghcLexerSource} ${alex}
      '';
      expected = "alex-ghc612-lexers-ok";
    };
  };
}
