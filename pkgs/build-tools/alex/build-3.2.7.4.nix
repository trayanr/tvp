# Alex 3.2.7 uses two authored CPP templates and expands macros in generated
# Haskell, with the original Cabal Simple procedure and split base packages.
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
  ffi,
  numactl,
  taggedSource,
  ghcLexerSource,
  sphinx ? null,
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
    gmp
    ffi
    numactl
    taggedSource
    ghcLexerSource
    sphinx
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    templateDirectory = "share/alex-${final.version}";
    grammarDirectory = "share/alex/grammars";
    generatedScannerDirectory = "share/alex/generated-scanners";
    nativeExecutable = "libexec/alex/alex";
  };
  editableFeatures = [ "templateFiles" ];
  buildFeatures = {
    nativeGhc = true;
    upstreamCabalSetup = true;
    authoredScannerBootstrap = true;
    sourceGenerations = 2;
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
    arbitraryRegexRepetitions = true;
    templateHaskellEpilogues = true;
    documentationSources = true;
    renderedDocumentation = final.sphinx != null;
    documentationPrerequisites = [ "#606" ];
    ghcLexerCompatibility = "9.4.8";
    templateFiles = [
      "AlexTemplate.hs"
      "AlexWrappers.hs"
    ];
  };
  environment = {
    tools = [
      final.ghc
      final.bootstrapAlex
      final.happy
      tools.diffutils
      tools.findutils
      tools.gnutar
      tools.gzip
    ]
    ++ lib.optional (final.sphinx != null) final.sphinx;
    libraries = [ final.gmp ];
  };
  runtime = {
    shell = tools.bash;
    # The static Haskell archives still link against the RTS's system libraries.
    libraries = [
      final.gmp
      final.ffi
      final.numactl
    ];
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
      mkdir shipped grammar tagged-release
      tar -xzf ${final.taggedSource} --strip-components=1 -C tagged-release
      for template in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do
        cmp "data/$template" "tagged-release/data/$template"
      done
      cmp src/Scan.x.boot tagged-release/src/Scan.x
      cmp src/Parser.y.boot tagged-release/src/Parser.y
      mv src/Scan.hs src/Parser.hs shipped/
      cp src/Scan.x.boot grammar/Scan.x
      cp src/Parser.y.boot grammar/Parser.y
      test -z "$(find src -type f \( -name '*.o' -o -name '*.hi' -o -name '*.a' -o -name '*.so' \) -print)"
      ${final.happy}/bin/happy -o src/Parser.hs grammar/Parser.y
      ${final.bootstrapAlex}/bin/alex -g -o src/Scan.hs grammar/Scan.x
      sha256sum grammar/* data/* src/Parser.hs src/Scan.hs > authored-inputs.sha256
    '')
    (command "alex.native-generations" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      ${final.ghc}/bin/ghc --make -v0 -no-user-package-db -package Cabal Setup.hs -o Setup
      build() {
        rm -rf dist
        ./Setup configure --global --disable-tests \
          --with-compiler=${final.ghc}/bin/ghc --with-hc-pkg=${final.ghc}/bin/ghc-pkg \
          --ghc-options=-static --prefix=/ --bindir=/libexec/alex \
          --datadir=/share --datasubdir=alex-${final.version} --docdir=/share/doc/alex
        ./Setup build -j"$NIX_BUILD_CORES"
      }
      mkdir gen1 gen2
      build
      dist/build/alex/alex -t "$PWD/data" -g -o gen1/Scan.hs grammar/Scan.x
      cp gen1/Scan.hs src/Scan.hs
      build
      dist/build/alex/alex -t "$PWD/data" -g -o gen2/Scan.hs grammar/Scan.x
      cmp gen1/Scan.hs gen2/Scan.hs
      sha256sum gen1/Scan.hs gen2/Scan.hs src/Parser.hs > source-generations.sha256
    '')
    (command "alex.install" ''
      ./Setup copy --destdir="$out"
      test -x "$out/${final.sourceLayout.nativeExecutable}"
      for template in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do
        cmp "data/$template" "$out/${final.sourceLayout.templateDirectory}/$template"
      done
      install -d "$out/${final.sourceLayout.grammarDirectory}" \
        "$out/${final.sourceLayout.generatedScannerDirectory}/gen1" \
        "$out/${final.sourceLayout.generatedScannerDirectory}/gen2" \
        "$out/share/doc/alex/source"
      cp grammar/Scan.x grammar/Parser.y "$out/${final.sourceLayout.grammarDirectory}/"
      cp gen1/Scan.hs "$out/${final.sourceLayout.generatedScannerDirectory}/gen1/"
      cp gen2/Scan.hs "$out/${final.sourceLayout.generatedScannerDirectory}/gen2/"
      cp src/Parser.hs "$out/${final.sourceLayout.generatedScannerDirectory}/"
      cp -r shipped "$out/${final.sourceLayout.generatedScannerDirectory}/"
      cp -r tagged-release/doc examples tests "$out/share/doc/alex/source/"
      cp README.md CHANGELOG.md authored-inputs.sha256 source-generations.sha256 "$out/share/doc/alex/"
      install -Dm644 LICENSE "$out/share/licenses/alex/LICENSE"
      install -Dm644 tagged-release/src/Data/LICENSE.txt "$out/share/licenses/alex/Data.Ranged-LICENSE.txt"
      ${lib.optionalString (final.sphinx != null) ''
        ${final.sphinx}/bin/sphinx-build -n -W --keep-going -b html tagged-release/doc "$out/share/doc/alex/html"
      ''}
    '')
    (steps.split "alex.finalize")
    (outputs.copyArtifacts { })
    (steps.command
      {
        cwd = ".";
        environment = { };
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
    description = "Source-built Alex lexer generator with native and portable Haskell targets";
    homepage = "https://www.haskell.org/alex/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "alex";
  };
}
