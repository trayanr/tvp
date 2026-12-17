{ package, context, ... }:
let
  dependencies = package.tvp.declaredDependencies;
  ghc = dependencies.ghc;
  happy = "${dependencies.happy}/bin/happy";
  tools = package.specification.base.tools;
  alex = "${package}/bin/alex";
  templates = "${package}/${package.specification.sourceLayout.templateDirectory}";
  grammars = "${package}/${package.specification.sourceLayout.grammarDirectory}";
  generated = "${package}/${package.specification.sourceLayout.generatedScannerDirectory}";
  upstreamTests = "${package}/share/doc/alex/source/tests";
  compile = "${tools.coreutils}/bin/timeout --kill-after=5s 120s ${ghc}/bin/ghc +RTS -K50M -RTS --make -j\"$NIX_BUILD_CORES\" -v0 -XBangPatterns -no-user-package-db -hide-all-packages -package base -package array -package bytestring -package ghc-prim";
  pure = ''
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
      tools = [
        ghc
        tools.python
      ];
      script = pure + ''
        bounded ${tools.python}/bin/python3 -B ${./wrappers.py} ${../gscan.x}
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
        dependencies.happy
        tools.python
        tools.diffutils
        tools.grep
      ];
      script = pure + ''
        test "$(bounded ${alex} --version)" = 'Alex version ${package.version}, (c) 2003 Chris Dornan and Simon Marlow'
        bounded ${alex} --help > help.txt
        for option in --outfile --info --template --ghc --debug --latin1 --tab-size --help --version; do
          ${tools.grep}/bin/grep -F -- "$option" help.txt >&2
        done
        test -s ${package}/share/man/man1/alex.1
        case "$(cat ${package}/share/man/man1/alex.1)" in
          *'@DATADIR@'*|*'@DOCDIR@'*|*'@VERSION@'*) exit 1 ;;
        esac
        for name in ${builtins.concatStringsSep " " package.specification.buildFeatures.templateFiles}; do
          test -s '${templates}'/"$name"
        done
        # Both release products are provenance only. Native compilation starts
        # from fresh authored grammar outputs, not these archived .hs files.
        test -s '${generated}/shipped/Scan.hs'
        ${tools.grep}/bin/grep -F -- '-- parser produced by Happy Version 1.19.10' '${generated}/shipped/Parser.hs' >&2
        mkdir grammar
        cp '${grammars}'/Scan.x '${grammars}'/Parser.y grammar/
        bounded ${alex} -g -o Scan.hs grammar/Scan.x
        ${tools.diffutils}/bin/cmp Scan.hs '${generated}'/gen2/Scan.hs
        ${tools.diffutils}/bin/cmp '${generated}'/gen1/Scan.hs '${generated}'/gen2/Scan.hs
        # The archive's scanner has the3.2.4-era import layout. It is not a
        # full-source expectation for the new3.2.5 emitter. Keep that provenance
        # explicit; both fresh native generations still compare byte-for-byte.
        bounded ${tools.python}/bin/python3 -B - '${generated}/shipped/Scan.hs' Scan.hs <<'PY'
        from pathlib import Path
        import sys
        archived, fresh = [Path(name).read_text() for name in sys.argv[1:]]
        assert 'import Data.Array\nimport Data.Array.Base (unsafeAt)' in archived
        assert 'import Data.Array\n#else\nimport Array' in fresh
        assert 'import Data.Array.Base (unsafeAt)\nimport GHC.Exts' in fresh
        PY
        bounded ${happy} -o Parser.hs grammar/Parser.y
        ${tools.diffutils}/bin/cmp Parser.hs '${generated}/Parser.hs'
        cp ${../basic.x} Basic.x
        bounded ${alex} --info=Basic.info -o Plain.hs Basic.x
        bounded ${alex} -g -o Packed.hs Basic.x
        test -s Basic.info
        bounded ${tools.python}/bin/python3 -B ${./compare-tables.py} Plain.hs Packed.hs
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
        # Tab positions are real wrapper behavior. The default8 columns are
        # checked by the wrapper suite; this fixture requires a4-column setting.
        mkdir custom-tab
        (
          cd custom-tab
          bounded ${alex} --tab-size=4 -g -o Main.hs ${./tab-size.x}
          ${compile} Main.hs -o tabs >&2
          test "$(bounded ./tabs)" = alex-tab-size-ok
        )
        if bounded ${alex} --tab-size=invalid -o RejectedTab.hs Basic.x >tab.stdout 2>tab.stderr; then exit 1; fi
        ${tools.grep}/bin/grep -F -- '-s/--tab-size option is not a valid integer' tab.stderr >&2
        # Three small upstream fixtures cover the source era's %token,
        # %action and %typeclass interfaces, including a ByteString/user-state
        # wrapper. Run these fixtures directly, not the upstream test runner.
        for mode in portable ghc; do
          flags=()
          if test "$mode" = ghc; then flags=(--ghc); fi
          for fixture in basic_typeclass default_typeclass monadUserState_typeclass_bytestring; do
            mkdir "$fixture-$mode"
            (
              cd "$fixture-$mode"
              bounded ${alex} "''${flags[@]}" -o Main.hs '${upstreamTests}/'"$fixture.x" >&2
              ${compile} Main.hs -o typeclass >&2
              bounded ./typeclass
            )
          done
        done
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
        cp ${../3.1.3/ghc-shaped.x} GhcShape.x
        for mode in portable ghc; do
          flags=()
          if test "$mode" = ghc; then flags=(--ghc); fi
          bounded ${alex} "''${flags[@]}" -o Main.hs GhcShape.x
          mkdir "obj-$mode"
          ${compile} -fforce-recomp -odir "obj-$mode" -hidir "obj-$mode" Main.hs -o "shape-$mode" >&2
          test "$(bounded ./shape-"$mode")" = alex-ghc-lexer-ok
        done
        # Strictly regenerate all three GHC8.8.4 products and the fourth
        # shipped Cabal lexer. Only blank/source-location lines are normalized.
        bounded ${tools.python}/bin/python3 -B ${./ghc-lexers.py} ${package.specification.ghcLexerSource} ${alex}
      '';
      expected = "alex-ghc884-lexers-ok";
    };
  };
}
