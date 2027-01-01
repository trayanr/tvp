# Complete native Alex2.3.5 procedure. Template/wrapper generation follows
# this release's Setup.lhs; both compiler grammars are rebuilt from source.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  bootstrapAlex,
  happy,
  gmp,
  ghcLexerSource,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "alex";
  artifactName = "${final.pname}-${final.version}";
  inherit base src version ghc bootstrapAlex happy gmp ghcLexerSource;
  inherit (tools) bash coreutils;
  sourceLayout = {
    templateDirectory = "share/alex-2.3.5";
    grammarDirectory = "share/alex/grammars";
    generatedScannerDirectory = "share/alex/generated-scanners";
    nativeExecutable = "libexec/alex/alex";
  };
  editableFeatures = [ "templateFiles" ];
  buildFeatures = {
    profile = "native-ghc612-authored-grammars";
    nativeGhc = true;
    authoredScannerBootstrap = true;
    sourceGenerations = 2;
    completeGenerations = 2;
    portableTargets = true;
    ghcTargets = true;
    debugTargets = true;
    infoOutput = true;
    latin1 = true;
    unicode = false;
    longestMatch = true;
    rulePriority = true;
    startCodes = true;
    rightContexts = true;
    userPredicates = true;
    customInput = true;
    byteStringWrappers = true;
    userStateWrappers = true;
    splitBasePackages = true;
    wrappers = [
      "basic" "basic-bytestring" "strict-bytestring"
      "posn" "posn-bytestring" "monad" "monad-bytestring"
      "monadUserState" "monadUserState-bytestring" "gscan"
    ];
    templateFiles = [
      "AlexTemplate" "AlexTemplate-ghc" "AlexTemplate-debug" "AlexTemplate-ghc-debug"
      "AlexWrapper-basic" "AlexWrapper-basic-bytestring" "AlexWrapper-strict-bytestring"
      "AlexWrapper-posn" "AlexWrapper-posn-bytestring" "AlexWrapper-monad"
      "AlexWrapper-monad-bytestring" "AlexWrapper-monadUserState"
      "AlexWrapper-monadUserState-bytestring" "AlexWrapper-gscan"
    ];
    ghcLexerCompatibility = "7.4.2";
    documentationSources = true;
    manpage = true;
    renderedDocumentation = false;
    documentationPrerequisites = [ "#514" "#515" "#516" ];
  };
  environment = {
    tools = [
      final.ghc final.bootstrapAlex final.happy tools.python tools.perl
      tools.grep tools.sed tools.findutils tools.diffutils
    ];
    libraries = [ final.gmp ];
  };
  runtime = {
    shell = tools.bash;
    libraries = [ final.gmp ];
  };
  plan = steps.sequence [
    (steps.unpack { src = final.src; compression = "gzip"; })
    (command "alex.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir shipped grammar compiler-tmp
      # The release contains generated modules both in src and under dist.
      # They are comparison/provenance data only; no release-generated
      # parser or scanner can reach either native compiler invocation.
      cp src/Scan.hs shipped/Scan-source.hs
      cp dist/build/alex/alex-tmp/Scan.hs shipped/Scan-dist.hs
      cp dist/build/alex/alex-tmp/Parser.hs shipped/Parser-dist.hs
      cp src/Parser.y grammar/Parser.y
      cp src/Scan.x grammar/Scan.x
      rm -rf dist
      rm -f src/Parser.hs src/Scan.hs
      find . -type f \( -name '*.o' -o -name '*.hi' -o -name '*.a' \) -delete
      cat > src/Paths_alex.hs <<'EOF'
      module Paths_alex (version, getDataDir) where
      import Data.Version (Version(..))
      import System.Environment (getEnv)
      version :: Version
      version = Version [${lib.replaceStrings [ "." ] [ "," ] final.version}] []
      getDataDir :: IO FilePath
      getDataDir = getEnv "ALEX_DATADIR"
      EOF
    '')
    (command "alex.complete-templates" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp"
      # Original Setup.lhs's four target templates and ten wrappers,
      # including lazy/strict ByteString and both user-state variants.
      template() {
        source=$1; target=$2; shift 2
        ${final.ghc}/bin/ghc -o "templates/$target.hspp" -E -cpp "templates/$source" "$@"
        ${tools.perl}/bin/perl -pe 's/^#\s+(\d+)\s+("[^"]*")(\s+\d+)*/{-# LINE \1 \2 #-}/g;s/\$(Id:.*)\$/\1/g' \
          "templates/$target.hspp" > "templates/$target"
        rm "templates/$target.hspp"
      }
      template GenericTemplate.hs AlexTemplate
      template GenericTemplate.hs AlexTemplate-ghc -DALEX_GHC
      template GenericTemplate.hs AlexTemplate-debug -DALEX_DEBUG
      template GenericTemplate.hs AlexTemplate-ghc-debug -DALEX_GHC -DALEX_DEBUG
      template wrappers.hs AlexWrapper-basic -DALEX_BASIC
      template wrappers.hs AlexWrapper-basic-bytestring -DALEX_BASIC_BYTESTRING
      template wrappers.hs AlexWrapper-strict-bytestring -DALEX_STRICT_BYTESTRING
      template wrappers.hs AlexWrapper-posn -DALEX_POSN
      template wrappers.hs AlexWrapper-posn-bytestring -DALEX_POSN_BYTESTRING
      template wrappers.hs AlexWrapper-monad -DALEX_MONAD
      template wrappers.hs AlexWrapper-monad-bytestring -DALEX_MONAD_BYTESTRING
      template wrappers.hs AlexWrapper-monadUserState -DALEX_MONAD -DALEX_MONAD_USER_STATE
      template wrappers.hs AlexWrapper-monadUserState-bytestring -DALEX_MONAD_BYTESTRING -DALEX_MONAD_USER_STATE
      template wrappers.hs AlexWrapper-gscan -DALEX_GSCAN
      for name in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do test -s "templates/$name"; done
    '')
    (command "alex.native-generations" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp" ALEX_DATADIR="$PWD/templates"
      ${final.happy}/bin/happy -o src/Parser.hs grammar/Parser.y
      ${final.bootstrapAlex}/bin/alex -g -o src/Scan.hs grammar/Scan.x
      build() {
        generation=$1
        mkdir "obj-$generation"
        # GHC6.12 --make has no module parallelism; these 16 compiler
        # modules are an ordered source bootstrap, not a hidden make -j1.
        # The first scanner is authored output from Alex2.3.2 and retains
        # that template era's strict patterns. The actual native compiler
        # enables BangPatterns; the installed 2.3.5 templates stay unchanged.
        ${final.ghc}/bin/ghc +RTS -K50M -RTS --make -v0 -cpp -XBangPatterns -O \
          -package haskell98 -package array -package containers -package directory \
          -isrc -odir "obj-$generation" -hidir "obj-$generation" src/Main.hs -o "alex-$generation"
      }
      build 1
      mkdir gen1 gen2
      ./alex-1 -g -o gen1/Scan.hs grammar/Scan.x
      cp gen1/Scan.hs src/Scan.hs
      build 2
      ./alex-2 -g -o gen2/Scan.hs grammar/Scan.x
      cmp gen1/Scan.hs gen2/Scan.hs
      printf '%s\n' 'Alex2.3.5: native fresh-scanner fixed point verified' >&2
    '')
    (command "alex.install" ''
      install -Dm755 alex-2 "$out/${final.sourceLayout.nativeExecutable}"
      install -d "$out/${final.sourceLayout.templateDirectory}" \
        "$out/${final.sourceLayout.grammarDirectory}" \
        "$out/${final.sourceLayout.generatedScannerDirectory}/gen1" \
        "$out/${final.sourceLayout.generatedScannerDirectory}/gen2" \
        "$out/share/doc/alex/source" "$out/share/licenses/alex"
      for name in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do
        cp "templates/$name" "$out/${final.sourceLayout.templateDirectory}/"
      done
      cp grammar/*.x grammar/*.y "$out/${final.sourceLayout.grammarDirectory}/"
      cp gen1/Scan.hs "$out/${final.sourceLayout.generatedScannerDirectory}/gen1/"
      cp gen2/Scan.hs "$out/${final.sourceLayout.generatedScannerDirectory}/gen2/"
      cp src/Parser.hs "$out/share/alex/generated-scanners/Parser.hs"
      cp -r shipped "$out/share/alex/generated-scanners/"
      cp -r src templates doc examples tests "$out/share/doc/alex/source/"
      cp Setup.lhs alex.cabal README ANNOUNCE TODO source-inputs.sha256 "$out/share/doc/alex/"
      cp ${./README-native-2.3.5.md} "$out/share/doc/alex/TVP.md"
      cp LICENSE "$out/share/licenses/alex/LICENSE"
      install -Dm644 doc/alex.1.in "$out/share/man/man1/alex.1"
    '')
    (steps.split "alex.finalize")
    (outputs.copyArtifacts { })
    (steps.command {
      cwd = ".";
      environment.tools = [ tools.grep tools.sed ];
    } "alex.runtime-data" ''
      install -d "$out/bin"
      cat > "$out/bin/alex" <<EOF
      #!${final.runtime.shell}/bin/bash
      export ALEX_DATADIR="\''${alex_datadir:-$out/${final.sourceLayout.templateDirectory}}"
      exec "$out/${final.sourceLayout.nativeExecutable}" "\$@"
      EOF
      chmod +x "$out/bin/alex"
      sed -i -e 's|@VERSION@|${final.version}|g' \
        -e "s|@DATADIR@|$out/${final.sourceLayout.templateDirectory}|g" \
        -e "s|@DOCDIR@|$out/share/doc/alex|g" "$out/share/man/man1/alex.1"
      if ${tools.grep}/bin/grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out"; then
        printf '%s\n' 'Alex output retains an internal artifact prefix.' >&2
        exit 1
      fi
    '')
    (outputs.rpaths { paths = [ "libexec" ]; libraries = final.runtime.libraries; elfKinds = [ "runtime" ]; })
    (outputs.checkPaths { paths = [ "libexec" ]; elfKinds = [ "runtime" ]; })
  ];
  meta = {
    description = "Native Alex2.3.5 with authored grammar bootstrap and every portable/GHC/ByteString wrapper";
    homepage = "https://www.haskell.org/alex/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "alex";
  };
}
