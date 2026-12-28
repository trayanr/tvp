# Native generator procedure adapted from Andrea Bedini's pinned
# ghc66/happy116.nix. Attribution and license: bootstrap/haskell.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  bootstrapHappy,
  gmp,
  referenceSource,
  referenceRevision,
  compatibilitySource,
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
    referenceSource
    referenceRevision
    compatibilitySource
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
    profile = "native-ghc622-source-bootstrap";
    nativeGhc = true;
    sourceGenerations = 2;
    functionParsers = true;
    arrayParsers = true;
    strictParsers = true;
    monadicParsers = true;
    multipleParsers = true;
    partialParsers = true;
    attributes = true;
    glr = true;
    ghcTargets = true;
    coerceTargets = true;
    parserDebug = true;
    portableGlrDebug = true;
    developerDiagnostics = true;
    parameterizedRules = false;
    parameterizedRulesRestriction = "Introduced after Happy1.16; its authored Parser.ly supports plain rule identifiers.";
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
      tools.gnutar
      tools.gzip
      tools.bzip2
      tools.patch
      tools.grep
      tools.sed
      tools.findutils
      tools.diffutils
    ];
    libraries = [ final.gmp ];
  };
  runtime = {
    shell = tools.bash;
    libraries = [ final.gmp ];
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision;
    author = "Andrea Bedini";
    role = "Native Happy1.16 authored-grammar regeneration, template preprocessing and two-generation procedure";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "happy.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir reference compatibility compat shipped compiler-tmp
      tar -xzf ${final.referenceSource} --strip-components=1 -C reference
      tar -xjf ${final.compatibilitySource} --strip-components=1 -C compatibility \
        ghc-6.6/libraries/base/Data/Version.hs ghc-6.6/libraries/base/LICENSE \
        ghc-6.6/libraries/Cabal/Distribution/Compat/ReadP.hs ghc-6.6/libraries/Cabal/LICENSE
      mkdir -p compat/Data compat/Distribution/Compat
      cp compatibility/libraries/base/Data/Version.hs compat/Data/
      cp compatibility/libraries/Cabal/Distribution/Compat/ReadP.hs compat/Distribution/Compat/
      # Use the complete upstream older-GHC compatibility implementation.
      sha256sum compat/Data/Version.hs compat/Distribution/Compat/ReadP.hs \
        reference/ghc66/happy116.nix reference/ghc66/cpp-template.sh \
        reference/ghc622/tools/fix-generated-parsers.sh reference/ghc66/cmp-generated.sh > compatibility-inputs.sha256
      for patch in ${./patches/0008-native-debug-set-1.16.patch} ${./patches/0009-glr-debug-io-1.16.patch} ${./patches/0010-eof-error-token-1.16.patch}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < "$patch" > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      done
      test -s src/Parser.ly
      test -s src/AttrGrammarParser.ly
      mv src/Parser.hs shipped/
      rm -f src/AttrGrammarParser.hs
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
        t() { ${tools.bash}/bin/bash ../reference/ghc66/cpp-template.sh ${final.ghc}/bin/ghc "$@"; }
        t GenericTemplate.hs HappyTemplate
        t GenericTemplate.hs HappyTemplate-ghc -DHAPPY_GHC
        t GenericTemplate.hs HappyTemplate-coerce -DHAPPY_GHC -DHAPPY_COERCE
        t GenericTemplate.hs HappyTemplate-arrays -DHAPPY_ARRAY
        t GenericTemplate.hs HappyTemplate-arrays-ghc -DHAPPY_ARRAY -DHAPPY_GHC
        t GenericTemplate.hs HappyTemplate-arrays-coerce -DHAPPY_ARRAY -DHAPPY_GHC -DHAPPY_COERCE
        t GenericTemplate.hs HappyTemplate-arrays-debug -DHAPPY_ARRAY -DHAPPY_DEBUG
        t GenericTemplate.hs HappyTemplate-arrays-ghc-debug -DHAPPY_ARRAY -DHAPPY_GHC -DHAPPY_DEBUG
        t GenericTemplate.hs HappyTemplate-arrays-coerce-debug -DHAPPY_ARRAY -DHAPPY_GHC -DHAPPY_COERCE -DHAPPY_DEBUG
        t GLR_Base.lhs GLR_Base
        t GLR_Lib.lhs GLR_Lib
        t GLR_Lib.lhs GLR_Lib-ghc -DHAPPY_GHC
        t GLR_Lib.lhs GLR_Lib-ghc-debug -DHAPPY_GHC -DHAPPY_DEBUG
        # The CLI selects this supported suffix; Setup omitted the file.
        t GLR_Lib.lhs GLR_Lib-debug -DHAPPY_DEBUG
      )
      for template in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do test -s "templates/$template"; done
    '')
    (command "happy.native-generations" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp"
      for parser in Parser AttrGrammarParser; do
        ${final.bootstrapHappy}/bin/happy -o"src/$parser.hs" "src/$parser.ly"
      done
      ${tools.bash}/bin/bash reference/ghc622/tools/fix-generated-parsers.sh src/Parser.hs src/AttrGrammarParser.hs
      build() {
        generation=$1
        mkdir "obj-$generation"
        (
          cd src
          ${final.ghc}/bin/ghc +RTS -K50M -RTS --make -v0 -cpp -DDEBUG -fglasgow-exts -O \
            -package lang -package text -i../compat -i. \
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
      cp reference/ghc66/cmp-generated.sh "$out/share/happy/generated-parsers/"
      cp -r compat "$out/share/doc/happy/compatibility-source"
      cp source-inputs.sha256 compatibility-inputs.sha256 "$out/share/doc/happy/"
      cp doc/happy.xml doc/fptools.css README CHANGES "$out/share/doc/happy/"
      cp ${./README-native-1.16.md} "$out/share/doc/happy/TVP.md"
      cp LICENSE "$out/share/licenses/happy/LICENSE"
      cp reference/LICENSE "$out/share/licenses/happy/Andrea-Bedini-BSD-3-Clause"
      cp compatibility/libraries/base/LICENSE "$out/share/licenses/happy/GHC-base-LICENSE"
      cp compatibility/libraries/Cabal/LICENSE "$out/share/licenses/happy/Cabal-LICENSE"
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
    description = "Complete native Happy1.16 with authored parser regeneration and portable/GHC/GLR backends";
    homepage = "https://www.haskell.org/happy/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
