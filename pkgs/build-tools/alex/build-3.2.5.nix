# Simple-Cabal source era: regenerate authored boot grammars and every template.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  bootstrapAlex,
  happy,
  cpphs,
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
  inherit
    base
    src
    version
    ghc
    bootstrapAlex
    happy
    cpphs
    gmp
    ghcLexerSource
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    templateDirectory = "share/alex-3.2.5";
    grammarDirectory = "share/alex/grammars";
    generatedScannerDirectory = "share/alex/generated-scanners";
    nativeExecutable = "libexec/alex/alex";
  };
  editableFeatures = [ "templateFiles" ];
  buildFeatures = {
    profile = "native-ghc80-authored-grammars";
    nativeGhc = true;
    upstreamCabalSetup = true;
    authoredScannerBootstrap = true;
    sourceGenerations = 2;
    completeGenerations = 2;
    portableTargets = true;
    ghcTargets = true;
    debugTargets = true;
    predicateFreeGhcTarget = true;
    infoOutput = true;
    latin1 = true;
    unicode = true;
    sourceEncodingDirective = true;
    configurableTabSize = true;
    explicitTokenActionAndTypeclass = true;
    longestMatch = true;
    rulePriority = true;
    startCodes = true;
    rightContexts = true;
    userPredicates = true;
    customInput = true;
    byteStringWrappers = true;
    userStateWrappers = true;
    splitBasePackages = true;
    legacyBaseRestriction = "The small_base=False monolithic base interface is incompatible with GHC8.0.2's actual split base/array/containers/directory ABI. Broader older-compiler profiles remain on #549.";
    wrappers = [
      "basic"
      "basic-bytestring"
      "strict-bytestring"
      "posn"
      "posn-bytestring"
      "monad"
      "monad-bytestring"
      "monadUserState"
      "monadUserState-bytestring"
      "gscan"
    ];
    templateFiles = [
      "AlexTemplate"
      "AlexTemplate-ghc"
      "AlexTemplate-ghc-nopred"
      "AlexTemplate-ghc-debug"
      "AlexTemplate-debug"
      "AlexWrapper-basic"
      "AlexWrapper-basic-bytestring"
      "AlexWrapper-strict-bytestring"
      "AlexWrapper-posn"
      "AlexWrapper-posn-bytestring"
      "AlexWrapper-monad"
      "AlexWrapper-monad-bytestring"
      "AlexWrapper-monadUserState"
      "AlexWrapper-monadUserState-bytestring"
      "AlexWrapper-gscan"
    ];
    ghcLexerCompatibility = "8.8.4";
    documentationSources = true;
    manpage = true;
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
      final.bootstrapAlex
      final.happy
      final.cpphs
      tools.python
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
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "alex.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      mkdir -p "$HOME" "$TMPDIR"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir shipped grammar
      cp src/Scan.hs src/Parser.hs shipped/
      mv data shipped/templates
      cp src/Parser.y.boot grammar/Parser.y
      cp src/Scan.x.boot grammar/Scan.x
      rm -f src/Parser.hs src/Scan.hs
      test -z "$(find . -type f \( -name '*.o' -o -name '*.hi' -o -name '*.a' -o -name '*.so' \) -print)"
      # Only authored grammar output can enter the first native compilation.
      ${final.happy}/bin/happy -o src/Parser.hs grammar/Parser.y
      ${final.bootstrapAlex}/bin/alex -g -o src/Scan.hs grammar/Scan.x
      sha256sum src/Parser.hs src/Scan.hs Setup.hs alex.cabal > authored-inputs.sha256
    '')
    (command "alex.source-templates" ''
      export LC_ALL=C LANG=C TZ=UTC0
      # Match the official tag's gen-alex-sdist procedure. All15 source-owned
      # outputs must agree with the archived comparison templates first.
      ${tools.python}/bin/python3 -B ${./templates-3.2.5.py} ${final.cpphs}/bin/cpphs
    '')
    (command "alex.upstream-native-generations" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      ${final.ghc}/bin/ghc --make -v0 -no-user-package-db -package Cabal Setup.hs -o Setup
      build() {
        generation=$1
        rm -rf dist
        ./Setup configure --global --flags=small_base --disable-tests \
          --with-compiler=${final.ghc}/bin/ghc --with-hc-pkg=${final.ghc}/bin/ghc-pkg \
          --ghc-options=-static \
          --prefix=/ --bindir=/libexec/alex --datadir=/share --datasubdir=alex-3.2.5 \
          --docdir=/share/doc/alex
        ./Setup build -j"$NIX_BUILD_CORES"
        cp dist/build/alex/alex "alex-$generation"
      }
      build 1
      mkdir gen1 gen2
      ./alex-1 -t "$PWD/data" -g -o gen1/Scan.hs grammar/Scan.x
      cp gen1/Scan.hs src/Scan.hs
      build 2
      ./alex-2 -t "$PWD/data" -g -o gen2/Scan.hs grammar/Scan.x
      cmp gen1/Scan.hs gen2/Scan.hs
      sha256sum gen1/Scan.hs gen2/Scan.hs src/Parser.hs > source-generations.sha256
      printf '%s\n' 'Alex3.2.5: fresh native scanner fixed point verified' >&2
    '')
    (command "alex.install" ''
      ./Setup copy --destdir="$out"
      test -x "$out/${final.sourceLayout.nativeExecutable}"
      for name in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do test -s "$out/${final.sourceLayout.templateDirectory}/$name"; done
      install -d "$out/${final.sourceLayout.grammarDirectory}" \
        "$out/${final.sourceLayout.generatedScannerDirectory}/gen1" \
        "$out/${final.sourceLayout.generatedScannerDirectory}/gen2" \
        "$out/share/doc/alex/source" "$out/share/licenses/alex"
      cp grammar/*.x grammar/*.y "$out/${final.sourceLayout.grammarDirectory}/"
      cp gen1/Scan.hs "$out/${final.sourceLayout.generatedScannerDirectory}/gen1/"
      cp gen2/Scan.hs "$out/${final.sourceLayout.generatedScannerDirectory}/gen2/"
      cp src/Parser.hs "$out/${final.sourceLayout.generatedScannerDirectory}/Parser.hs"
      cp -r shipped "$out/${final.sourceLayout.generatedScannerDirectory}/"
      cp -r src grammar templates doc examples tests "$out/share/doc/alex/source/"
      cp Setup.hs alex.cabal README.md CHANGELOG.md TODO source-inputs.sha256 authored-inputs.sha256 source-generations.sha256 template-agreement.json "$out/share/doc/alex/"
      cp ${./README-native-3.2.5.md} "$out/share/doc/alex/TVP.md"
      cp LICENSE "$out/share/licenses/alex/LICENSE"
      install -Dm644 doc/alex.1.in "$out/share/man/man1/alex.1"
    '')
    (steps.split "alex.finalize")
    (outputs.copyArtifacts { })
    (steps.command
      {
        cwd = ".";
        environment.tools = [
          tools.grep
          tools.sed
        ];
      }
      "alex.runtime-data"
      ''
        install -d "$out/bin"
        cat > "$out/bin/alex" <<EOF
        #!${final.runtime.shell}/bin/bash
        export alex_datadir="\''${alex_datadir:-$out/${final.sourceLayout.templateDirectory}}"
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
    description = "Native Alex3.2.5 with all wrappers, overloaded token/action APIs and exact GHC8.8 scanner templates";
    homepage = "https://www.haskell.org/alex/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "alex";
  };
}
