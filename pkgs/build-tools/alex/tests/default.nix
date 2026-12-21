args@{ package, context, ... }:
if package.specification.buildFeatures.nativeGhc or false then
  if package.version == "3.2.7.4" then
    import ./3.2.7.4.nix args
  else if package.version == "3.2.5" then
    import ./3.2.5/default.nix args
  else if package.version == "3.1.3" then
    import ./3.1.3/default.nix args
  else if package.version == "2.3.5" then
    import ./2.3.5/default.nix args
  else
    import ./2.3.2/default.nix args
else
  let
    dependencies = package.tvp.declaredDependencies;
    microhs = dependencies.microhs;
    tools = package.specification.base.tools;
    modulePath = provider: "${provider}/${provider.specification.sourceLayout.moduleDirectory}";
    roots =
      map modulePath [
        dependencies.array
        dependencies.containers
      ]
      ++ [ "${microhs}/lib" ];
    moduleFlags = builtins.concatStringsSep " " (map (root: "-i${root}") roots);
    compile = "MHSCPPHS=${dependencies.cpphs}/bin/cpphs ${microhs}/bin/mhs -a -XCPP -i -i. ${moduleFlags}";
    alex = "${package}/bin/alex";
    templates = "${package}/${package.specification.sourceLayout.templateDirectory}";
    grammars = "${package}/${package.specification.sourceLayout.grammarDirectory}";
    generated = "${package}/${package.specification.sourceLayout.generatedScannerDirectory}";
    compareTables = "${tools.python}/bin/python3 -B ${./compare-tables.py}";
    common = ''
      test "$(cat ${package}/${package.specification.sourceLayout.dependencyPaths})" = '${builtins.concatStringsSep "\n" roots}'
    '';
  in
  context.mkSuite {
    inherit package;
    tests = {
      wrappers = {
        tools = [ microhs ];
        script = common + ''
          cp ${./basic.x} Basic.x
          cp ${./posn.x} Posn.x
          cp ${./monad.x} MonadLexer.x
          cp ${./gscan.x} Gscan.x
          for module in Basic Posn MonadLexer Gscan; do
            printf '%s\n' "alex: generate installed $module wrapper consumer" >&2
            ${alex} --outfile="$module.hs" "$module.x" >&2
          done
          cp ${./wrappers-main.hs} Main.hs
          printf '%s\n' 'alex: compile all four portable wrapper interfaces' >&2
          ${compile} Main -owrappers >&2
          ./wrappers
        '';
        expected = "alex-wrappers-ok";
      };
      generator = {
        tools = [
          microhs
          tools.python
          tools.diffutils
        ];
        script = common + ''
          case "$(${alex} --version)" in
            *'${package.version}'*) ;;
            *) printf '%s\n' 'installed Alex version mismatch' >&2; exit 1 ;;
          esac
          ${alex} --help > help.txt
          for option in --outfile --info --template --ghc --debug --help --version; do
            case "$(cat help.txt)" in
              *"$option"*) ;;
              *) printf '%s\n' "installed Alex help omits $option" >&2; exit 1 ;;
            esac
          done
          test -s ${package}/share/man/man1/alex.1
          for template in AlexTemplate AlexTemplate-ghc AlexTemplate-debug AlexTemplate-ghc-debug \
            AlexWrapper-basic AlexWrapper-posn AlexWrapper-monad AlexWrapper-gscan; do
            test -s '${templates}'/"$template"
          done
          printf '%s\n' 'alex: regenerate installed authored scanner grammar' >&2
          mkdir -p regen/src
          cp '${grammars}'/src/Scan.x regen/src/Scan.x
          (
            cd regen
            ${alex} --template='${templates}' --outfile=Scan.hs src/Scan.x >&2
            ${tools.diffutils}/bin/cmp Scan.hs '${generated}'/gen2/Scan.hs
          )
          ${tools.diffutils}/bin/cmp '${generated}'/gen1/Scan.hs '${generated}'/gen2/Scan.hs
          cp ${./basic.x} Basic.x
          printf '%s\n' 'alex: verify portable and packed normal/debug table modes' >&2
          ${alex} --info=Basic.info --template='${templates}' --outfile=Plain.hs Basic.x >&2
          test -s Basic.info
          case "$(cat Basic.info)" in
            *'Scanner : tokens'*'States  :'*) ;;
            *) printf '%s\n' 'DFA diagnostics omit scanner/state information' >&2; exit 1 ;;
          esac
          ${alex} --ghc --outfile=Packed.hs Basic.x >&2
          ${compareTables} Plain.hs Packed.hs
          ${alex} --debug --outfile=Basic.hs Basic.x >&2
          ${alex} --ghc --debug --outfile=PackedDebug.hs Basic.x >&2
          ${compareTables} Basic.hs PackedDebug.hs
          mkdir custom-templates
          cp '${templates}'/Alex* custom-templates/
          chmod u+w custom-templates/AlexWrapper-basic
          printf '%s\n' '-- TVP explicit template directory was used' >>custom-templates/AlexWrapper-basic
          ${alex} --template="$PWD/custom-templates" --outfile=Custom.hs Basic.x >&2
          case "$(cat Custom.hs)" in
            *'-- TVP explicit template directory was used'*) ;;
            *) printf '%s\n' 'explicit template directory was ignored' >&2; exit 1 ;;
          esac
          alex_datadir="$PWD/custom-templates" ${alex} --outfile=Environment.hs Basic.x >&2
          case "$(cat Environment.hs)" in
            *'-- TVP explicit template directory was used'*) ;;
            *) printf '%s\n' 'declared data-directory override was ignored' >&2; exit 1 ;;
          esac
          cp ${./generator-main.hs} Main.hs
          ${compile} Main -ogenerator >&2
          test "$(./generator 2>debug.log)" = alex-generator-ok
          case "$(cat debug.log)" in
            *'State:'*'Accept.'*'End of input.'*) ;;
            *) cat debug.log >&2; printf '%s\n' 'debug scanner emitted no state/accept/EOF trace' >&2; exit 1 ;;
          esac
          cat debug.log >&2
          cp ${./error-grammar.x} Bad.x
          printf '%s\n' 'alex: reject unterminated authored code with its original diagnostic' >&2
          if ${alex} --outfile=Rejected.hs Bad.x >rejected.stdout 2>rejected.stderr; then
            printf '%s\n' 'accepted unterminated code fragment' >&2
            exit 1
          fi
          case "$(cat rejected.stderr)" in
            *'Bad.x:'*'lexical error in code fragment at end of file'*) ;;
            *) cat rejected.stderr >&2; exit 1 ;;
          esac
          printf '%s\n' alex-generator-ok
        '';
        expected = "alex-generator-ok";
      };
      ghc-lexer = {
        tools = [
          microhs
          tools.python
        ];
        script = common + ''
          cp ${./ghc-shaped.x} GhcShape.x
          printf '%s\n' 'alex: generate and execute the custom GHC-shaped input/user interface' >&2
          ${alex} --outfile=Main.hs GhcShape.x >&2
          ${alex} --ghc --outfile=GhcShape-packed.hs GhcShape.x >&2
          ${compareTables} Main.hs GhcShape-packed.hs
          ${compile} Main -oghc-shaped >&2
          test "$(./ghc-shaped)" = alex-ghc-lexer-ok
          printf '%s\n' 'alex: regenerate actual GHC6.2.2 authored Lexer.x in both table modes' >&2
          ${tools.python}/bin/python3 -B ${./extract-ghc.py} ${package.specification.ghcLexerSource} Ghc622.x
          ${alex} --info=Ghc622.info --outfile=Ghc622-plain.hs Ghc622.x >&2
          ${alex} --ghc --outfile=Ghc622-packed.hs Ghc622.x >&2
          test -s Ghc622.info
          ${compareTables} Ghc622-plain.hs Ghc622-packed.hs
          # Whole-GHC lexer execution needs its declared compiler-library graph
          # and remains on #491. These files are generated from Lexer.x here;
          # the release's generated Lexer.hs is never read or treated as a seed.
          printf '%s\n' alex-ghc-lexer-ok
        '';
        expected = "alex-ghc-lexer-ok";
      };
    };
  }
