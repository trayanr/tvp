{ package, context, ... }:
let
  spec = package.specification;
  ghc = spec.ghc;
  tools = spec.base.tools;
  alex = "${package}/bin/alex";
  templates = "${package}/${spec.sourceLayout.templateDirectory}";
  grammars = "${package}/${spec.sourceLayout.grammarDirectory}";
  generated = "${package}/${spec.sourceLayout.generatedScannerDirectory}";
  compile = "${tools.coreutils}/bin/timeout --kill-after=5s 120s ${ghc}/bin/ghc --make -j\"$NIX_BUILD_CORES\" -v0 -XBangPatterns -no-user-package-db";
  environment = ''
    export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
    mkdir -p "$HOME" "$TMPDIR"
    unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
    bounded() { ${tools.coreutils}/bin/timeout --kill-after=5s 120s "$@"; }
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    wrappers = {
      tools = [ tools.python ];
      script = environment + ''
        bounded ${tools.python}/bin/python3 -B ${./3.2.5/wrappers.py} ${./gscan.x}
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
        tools.diffutils
        tools.grep
      ];
      script = environment + ''
        test "$(bounded ${alex} --version)" = 'Alex version ${package.version}, (c) 2003 Chris Dornan and Simon Marlow'
        test -s '${templates}/AlexTemplate.hs'
        test -s '${templates}/AlexWrappers.hs'
        test -s '${package}/share/doc/alex/source/doc/syntax.rst'
        test -s '${generated}/shipped/Scan.hs'
        grep -F -- '-- parser produced by Happy Version 1.20.1.1' '${generated}/shipped/Parser.hs' >&2
        mkdir grammar
        cp '${grammars}/Scan.x' '${grammars}/Parser.y' grammar/
        bounded ${alex} -g -o Scan.hs grammar/Scan.x
        cmp Scan.hs '${generated}/gen1/Scan.hs'
        cmp Scan.hs '${generated}/gen2/Scan.hs'
        bounded ${spec.happy}/bin/happy -o Parser.hs grammar/Parser.y
        cmp Parser.hs '${generated}/Parser.hs'

        cat > Token.x <<'ALEX'
        {
        {-# LANGUAGE TemplateHaskell #-}
        module Main where
        }
        %wrapper "basic"
        tokens :-
          $white+ ;
          a{10,12} { id }
          [0-9]+ { id }
        {
        main :: IO ()
        main =
          if $( [| alexScanTokens "aaaaaaaaaaaa 2026" |] ) == ["aaaaaaaaaaaa", "2026"]
          then putStrLn "alex-generator-ok"
          else error "bounded repetition or numeric token failed"
        }
        ALEX
        for mode in portable portable-debug ghc ghc-debug; do
          flags=()
          case "$mode" in
            portable-debug) flags=(--debug) ;;
            ghc) flags=(--ghc) ;;
            ghc-debug) flags=(--ghc --debug) ;;
          esac
          bounded ${alex} "''${flags[@]}" --info=Token.info -o Main.hs Token.x
          test -s Token.info
          mkdir "obj-$mode"
          ${compile} -fforce-recomp -odir "obj-$mode" -hidir "obj-$mode" Main.hs -o "generator-$mode" >&2
          test "$(bounded ./generator-"$mode" 2>debug.log)" = alex-generator-ok
          case "$mode" in
            *debug) grep -F 'Accept.' debug.log >&2 ;;
          esac
        done
        mkdir custom-templates
        cp '${templates}'/Alex*.hs custom-templates/
        chmod u+w custom-templates/AlexWrappers.hs
        printf '%s\n' '-- TVP custom wrapper data' >> custom-templates/AlexWrappers.hs
        bounded ${alex} --template="$PWD/custom-templates" -o Custom.hs Token.x
        alex_datadir="$PWD/custom-templates" bounded ${alex} -o Environment.hs Token.x
        for output in Custom.hs Environment.hs; do
          grep -F -- '-- TVP custom wrapper data' "$output" >&2
        done
        bounded ${alex} --tab-size=4 -g -o Main.hs ${./3.2.5/tab-size.x}
        mkdir obj-tabs
        ${compile} -fforce-recomp -odir obj-tabs -hidir obj-tabs Main.hs -o tabs >&2
        test "$(bounded ./tabs)" = alex-tab-size-ok
        printf '%s\n' alex-generator-ok
      '';
      expected = "alex-generator-ok";
    };
    ghc-lexers = {
      tools = [
        tools.gnutar
        tools.xz
      ];
      script = environment + ''
        tar -xJf ${spec.ghcLexerSource} --strip-components=3 \
          ghc-9.4.8/utils/genprimopcode/Lexer.x.source \
          ghc-9.4.8/utils/genprimopcode/Main.hs \
          ghc-9.4.8/utils/genprimopcode/Parser.hs \
          ghc-9.4.8/utils/genprimopcode/ParserM.hs \
          ghc-9.4.8/utils/genprimopcode/Syntax.hs
        mv Lexer.x.source Lexer.x
        bounded ${alex} -g -o Lexer.hs Lexer.x
        ${compile} Main.hs -o genprimopcode >&2
        cat > primops.txt <<'EOF'
        defaults
        primop FixtureOp "fixture#" GenPrimOp Int# -> Int#
        thats_all_folks
        EOF
        test "$(bounded ./genprimopcode --data-decl < primops.txt)" = $'data PrimOp\n   = FixtureOp'
        printf '%s\n' alex-ghc948-lexer-ok
      '';
      expected = "alex-ghc948-lexer-ok";
    };
  };
}
