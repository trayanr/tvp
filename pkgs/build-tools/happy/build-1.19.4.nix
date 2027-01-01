# Complete native Happy1.19.4 procedure: original Setup.lhs template matrix,
# with authored grammar regeneration before compilation. CPP line-marker
# normalization follows Andrea Bedini's ghc66/cpp-template.sh at revision
# 5ae701d7bc208637aee225dfd11d606718cf218c; attribution/license: bootstrap/haskell.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  bootstrapHappy,
  gmp,
  ghcParserSource,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "happy";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    bootstrapHappy
    gmp
    ghcParserSource
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    templateDirectory = "share/happy";
    grammarDirectory = "share/happy/grammars";
    generatedParserDirectory = "share/happy/generated-parsers";
    nativeExecutable = "libexec/happy/happy";
  };
  editableFeatures = [ "templateFiles" ];
  buildFeatures = {
    profile = "native-ghc74-source-bootstrap";
    nativeGhc = true;
    sourceGenerations = 2;
    functionParsers = true;
    arrayParsers = true;
    strictParsers = true;
    monadicParsers = true;
    multipleParsers = true;
    partialParsers = true;
    parameterizedRules = true;
    attributes = true;
    glr = true;
    ghcTargets = true;
    coerceTargets = true;
    parserDebug = true;
    portableGlrDebug = true;
    developerDiagnostics = true;
    splitBasePackages = true;
    ghcParserCompatibility = "7.8.4";
    # The upstream small_base profile is mandatory with GHC7.4 base4.5:
    # array, containers and mtl are the compiler's actual bundled packages.
    templateFiles = [
      "HappyTemplate"
      "HappyTemplate-ghc"
      "HappyTemplate-coerce"
      "HappyTemplate-arrays"
      "HappyTemplate-arrays-ghc"
      "HappyTemplate-arrays-coerce"
      "HappyTemplate-arrays-debug"
      "HappyTemplate-arrays-ghc-debug"
      "HappyTemplate-arrays-coerce-debug"
      "GLR_Base"
      "GLR_Lib"
      "GLR_Lib-ghc"
      "GLR_Lib-ghc-debug"
      "GLR_Lib-debug"
    ];
    renderedDocumentation = false;
    documentationPrerequisites = [
      "#514"
      "#515"
      "#516"
    ];
  };
  environment = {
    tools = [
      final.ghc
      final.bootstrapHappy
      tools.perl
      tools.grep
      tools.sed
      tools.findutils
      tools.diffutils
      tools.patch
    ];
    libraries = [ final.gmp ];
  };
  runtime = {
    shell = tools.bash;
    libraries = [ final.gmp ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "happy.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir shipped compiler-tmp
      # This archive's generated compiler parsers are under dist, not src.
      # Retain them only as comparison data; no archived parser is compiled.
      cp dist/build/happy/happy-tmp/Parser.hs dist/build/happy/happy-tmp/AttrGrammarParser.hs shipped/
      # Both archived products identify Happy1.19.0; retain their provenance,
      # but rebuild every parser from the release's actual authored grammar.
      for parser in Parser AttrGrammarParser; do
        ${tools.grep}/bin/grep -F -- '-- parser produced by Happy Version 1.19.0' "shipped/$parser.hs"
      done
      rm -rf dist
      for patch in ${./patches/0016-native-debug-1.19.4.patch} ${./patches/0017-identity-applicative-1.19.4.patch}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < "$patch" > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      done
      sha256sum src/Grammar.lhs src/LALR.lhs templates/GLR_Lib.hs src/Main.lhs src/ProduceCode.lhs > configured-inputs.sha256
      test -s src/Parser.ly
      test -s src/AttrGrammarParser.ly
      rm -f src/Parser.hs src/AttrGrammarParser.hs
      find . -type f \( -name '*.o' -o -name '*.hi' -o -name '*.a' \) -delete
      cat > src/Paths_happy.hs <<'EOF'
      module Paths_happy (version, getDataDir) where
      import Data.Version
      import System.Environment (getEnv)
      version :: Version
      version = Version [${lib.replaceStrings [ "." ] [ "," ] final.version}] []
      getDataDir :: IO FilePath
      getDataDir = getEnv "HAPPY_DATADIR"
      EOF
    '')
    (command "happy.templates" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp"
      (
        cd templates
        template() {
          src=$1; dst=$2; shift 2
          ${final.ghc}/bin/ghc -o "$dst.hspp" -E -cpp "$src" "$@"
          ${tools.perl}/bin/perl -pe 's/^#\s+(\d+)\s+("[^"]*")(\s+\d+)*/{-# LINE \1 \2 #-}/g;s/\$(Id:.*)\$/\1/g' "$dst.hspp" > "$dst"
          rm "$dst.hspp"
        }
        template GenericTemplate.hs HappyTemplate
        template GenericTemplate.hs HappyTemplate-ghc -DHAPPY_GHC
        template GenericTemplate.hs HappyTemplate-coerce -DHAPPY_GHC -DHAPPY_COERCE
        template GenericTemplate.hs HappyTemplate-arrays -DHAPPY_ARRAY
        template GenericTemplate.hs HappyTemplate-arrays-ghc -DHAPPY_ARRAY -DHAPPY_GHC
        template GenericTemplate.hs HappyTemplate-arrays-coerce -DHAPPY_ARRAY -DHAPPY_GHC -DHAPPY_COERCE
        template GenericTemplate.hs HappyTemplate-arrays-debug -DHAPPY_ARRAY -DHAPPY_DEBUG
        template GenericTemplate.hs HappyTemplate-arrays-ghc-debug -DHAPPY_ARRAY -DHAPPY_GHC -DHAPPY_DEBUG
        template GenericTemplate.hs HappyTemplate-arrays-coerce-debug -DHAPPY_ARRAY -DHAPPY_GHC -DHAPPY_COERCE -DHAPPY_DEBUG
        template GLR_Base.hs GLR_Base
        template GLR_Lib.hs GLR_Lib
        template GLR_Lib.hs GLR_Lib-ghc -DHAPPY_GHC
        template GLR_Lib.hs GLR_Lib-ghc-debug -DHAPPY_GHC -DHAPPY_DEBUG
        # Main.lhs selects this supported suffix; upstream Setup omitted it.
        template GLR_Lib.hs GLR_Lib-debug -DHAPPY_DEBUG
      )
      for template in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do test -s "templates/$template"; done
    '')
    (command "happy.native-generations" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp"
      for parser in Parser AttrGrammarParser; do
        ${final.bootstrapHappy}/bin/happy -o"src/$parser.hs" "src/$parser.ly"
      done
      # GHC7.4 --make predates parallel module compilation. These ordered
      # generations also depend on each previous authored parser output.
      build() {
        generation=$1
        mkdir "obj-$generation"
        (
          cd src
          ${final.ghc}/bin/ghc +RTS -K50M -RTS --make -v0 -cpp -DDEBUG -fglasgow-exts -XMagicHash -XFlexibleContexts -O \
            -hide-all-packages -package base -package array -package containers -package mtl -i. \
            -odir "../obj-$generation" -hidir "../obj-$generation" Main.lhs -o "../happy-$generation"
        )
      }
      regenerate() {
        generation=$1
        mkdir "gen$generation"
        for parser in Parser AttrGrammarParser; do
          "./happy-$generation" -agc -t templates "src/$parser.ly" -o"gen$generation/$parser.hs"
        done
      }
      build 1
      regenerate 1
      cp gen1/Parser.hs gen1/AttrGrammarParser.hs src/
      build 2
      regenerate 2
      for parser in Parser AttrGrammarParser; do
        cmp "gen1/$parser.hs" "gen2/$parser.hs"
      done
      printf '%s\n' 'Happy1.19.4: native authored-parser fixed point verified' >&2
    '')
    (command "happy.install" ''
      install -Dm755 happy-2 "$out/${final.sourceLayout.nativeExecutable}"
      install -d "$out/share/happy/grammars/src" "$out/share/happy/generated-parsers/gen1" \
        "$out/share/happy/generated-parsers/gen2" "$out/share/doc/happy" "$out/share/licenses/happy"
      for template in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do
        cp "templates/$template" "$out/share/happy/"
      done
      cp src/Parser.ly src/AttrGrammarParser.ly "$out/share/happy/grammars/src/"
      cp gen1/*.hs "$out/share/happy/generated-parsers/gen1/"
      cp gen2/*.hs "$out/share/happy/generated-parsers/gen2/"
      cp -r shipped "$out/share/happy/generated-parsers/"
      cp source-inputs.sha256 configured-inputs.sha256 "$out/share/doc/happy/"
      cp -r src templates examples tests "$out/share/doc/happy/"
      cp Setup.lhs happy.cabal doc/happy.xml doc/fptools.css README CHANGES "$out/share/doc/happy/"
      cp ${./README-native-1.19.4.md} "$out/share/doc/happy/TVP.md"
      cp LICENSE "$out/share/licenses/happy/LICENSE"
      install -Dm644 doc/happy.1.in "$out/share/man/man1/happy.1"
    '')
    (steps.split "happy.finalize")
    (outputs.copyArtifacts { })
    (steps.command
      {
        cwd = ".";
        environment.tools = [
          tools.grep
          tools.sed
        ];
      }
      "happy.runtime-data"
      ''
        install -d "$out/bin"
        cat > "$out/bin/happy" <<EOF
        #!${final.runtime.shell}/bin/bash
        export HAPPY_DATADIR="$out/${final.sourceLayout.templateDirectory}"
        exec "$out/${final.sourceLayout.nativeExecutable}" "\$@"
        EOF
        chmod +x "$out/bin/happy"
        sed -i -e 's|@VERSION@|${final.version}|g' \
          -e "s|@LIBDIR@|$out/${final.sourceLayout.templateDirectory}|g" \
          -e "s|@DOCDIR@|$out/share/doc/happy|g" "$out/share/man/man1/happy.1"
        if ${tools.grep}/bin/grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out"; then
          printf '%s\n' 'Happy output retains an internal artifact prefix.' >&2
          exit 1
        fi
      ''
    )
    (outputs.rpaths {
      paths = [ "libexec" ];
      libraries = final.runtime.libraries;
      elfKinds = [ "runtime" ];
    })
    (outputs.checkPaths {
      paths = [ "libexec" ];
      elfKinds = [ "runtime" ];
    })
  ];
  meta = {
    description = "Complete native Happy1.19.4 with authored grammar regeneration, parameterized rules and portable/GHC/GLR backends";
    homepage = "https://www.haskell.org/happy/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "happy";
  };
}
