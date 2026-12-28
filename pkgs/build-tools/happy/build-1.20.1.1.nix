{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  bootstrapHappy,
  cpphs,
  gmp,
  ffi,
  numactl,
  releaseComparisonSource,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  templateNames = lib.concatStringsSep " " final.buildFeatures.templateFiles;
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
    cpphs
    gmp
    ffi
    numactl
    releaseComparisonSource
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
    prettyGrammar = true;
    constrainedMonadicLexers = true;
    rankNNonterminals = true;
    shiftDirective = true;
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
    platformDocumentationRestriction = "Upstream Windows CHM/HxS targets need hhc/Hxcomp. Source documentation and the manpage are installed.";
  };
  environment = {
    tools = [
      final.ghc
      final.bootstrapHappy
      final.cpphs
      tools.python
      tools.diffutils
      tools.findutils
      tools.gnutar
      tools.gzip
    ];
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
    (command "happy.authored-release-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0
      test -s src/Parser.ly
      test -s src/AttrGrammarParser.ly
      test ! -e src/Parser.hs
      test ! -e src/AttrGrammarParser.hs
      test -z "$(find src -type f \( -name '*.o' -o -name '*.hi' -o -name '*.a' -o -name '*.so' \) -print)"
      mkdir .hackage-reference shipped
      tar -xzf ${final.releaseComparisonSource} -C .hackage-reference --strip-components=1
      ${tools.python}/bin/python3 -B ${./prepare-1.20.1.1.py} "${final.cpphs}/bin/cpphs"
      for parser in Parser AttrGrammarParser; do
        cp ".hackage-reference/src/$parser.hs" "shipped/$parser.hs"
      done
      cat > src/Paths_happy.hs <<'HASKELL'
      module Paths_happy (version, getDataDir) where

      import Data.Version (Version (Version))
      import System.Environment (getEnv, lookupEnv)

      version :: Version
      version = Version [${lib.replaceStrings [ "." ] [ "," ] final.version}] []

      getDataDir :: IO FilePath
      getDataDir = lookupEnv "happy_datadir" >>= maybe (getEnv "HAPPY_DATADIR") return
      HASKELL
    '')
    (command "happy.native-generations" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      mkdir -p "$HOME" "$TMPDIR"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      for parser in Parser AttrGrammarParser; do
        ${final.bootstrapHappy}/bin/happy -o"src/$parser.hs" "src/$parser.ly"
      done
      build() {
        local generation=$1
        mkdir "obj-$generation"
        (
          cd src
          ${final.ghc}/bin/ghc --make -j"$NIX_BUILD_CORES" -v0 -static -cpp -DDEBUG \
            -XHaskell98 -XMagicHash -XFlexibleContexts -O -no-user-package-db \
            -hide-all-packages -package base -package array -package containers -package mtl \
            -odir "../obj-$generation" -hidir "../obj-$generation" Main.lhs -o "../happy-$generation"
        )
      }
      regenerate() {
        local generation=$1
        mkdir "gen$generation"
        for parser in Parser AttrGrammarParser; do
          "./happy-$generation" -agc -t data "src/$parser.ly" -o"gen$generation/$parser.hs"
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
    '')
    (command "happy.install" ''
      install -Dm755 happy-2 "$out/${final.sourceLayout.nativeExecutable}"
      install -d "$out/${final.sourceLayout.grammarDirectory}/src" \
        "$out/${final.sourceLayout.generatedParserDirectory}" "$out/share/doc/happy"
      for template in ${templateNames}; do
        cp "data/$template" "$out/${final.sourceLayout.templateDirectory}/"
      done
      cp src/Parser.ly src/AttrGrammarParser.ly "$out/${final.sourceLayout.grammarDirectory}/src/"
      cp -r gen1 gen2 shipped "$out/${final.sourceLayout.generatedParserDirectory}/"
      cp release-source-agreement.json template-agreement.json Setup.hs happy.cabal ChangeLog.md \
        "$out/share/doc/happy/"
      cp -r templates examples tests doc gen-happy-sdist "$out/share/doc/happy/"
      install -Dm644 LICENSE "$out/share/licenses/happy/LICENSE"
      install -Dm644 doc/happy.1.in "$out/share/man/man1/happy.1"
    '')
    (steps.split "happy.finalize")
    (outputs.copyArtifacts { })
    (steps.command
      {
        cwd = ".";
        environment.tools = [
          final.cpphs
          tools.patch
          tools.grep
          tools.sed
        ];
      }
      "happy.runtime-data"
      ''
        export LC_ALL=C LANG=C TZ=UTC0
        # Preserve the pristine template comparison and defer the GHC primitive
        # result types in the runtime GLR templates to the compiler they target.
        install -d templates data "$out/bin"
        cp "$out/share/doc/happy/templates/GLR_Lib.hs" templates/
        patch --batch --fuzz=0 -p1 < ${./patches/0018-defer-glr-primops-1.19.12.patch}
        patch --batch --fuzz=0 -p1 < ${./patches/0019-glr-prefix-bang-1.20.1.1.patch}
        ${final.cpphs}/bin/cpphs --linepragma -DHAPPY_GHC=1 templates/GLR_Lib.hs -Odata/GLR_Lib-ghc
        ${final.cpphs}/bin/cpphs --linepragma -DHAPPY_GHC=1 -DHAPPY_DEBUG=1 \
          templates/GLR_Lib.hs -Odata/GLR_Lib-ghc-debug
        for name in GLR_Lib-ghc GLR_Lib-ghc-debug; do
          grep -Eq '^\s*#if\s+__GLASGOW_HASKELL__\s*>=\s*708\s*$' "data/$name"
          install -m644 "data/$name" "$out/${final.sourceLayout.templateDirectory}/$name"
        done
        install -m644 ${./patches/0018-defer-glr-primops-1.19.12.patch} \
          "$out/share/doc/happy/defer-glr-primops.patch"
        install -m644 ${./patches/0019-glr-prefix-bang-1.20.1.1.patch} \
          "$out/share/doc/happy/glr-prefix-bang.patch"
        cat > "$out/bin/happy" <<EOF
        #!${final.runtime.shell}/bin/bash
        export HAPPY_DATADIR="$out/${final.sourceLayout.templateDirectory}"
        exec "$out/${final.sourceLayout.nativeExecutable}" "\$@"
        EOF
        chmod +x "$out/bin/happy"
        sed -i -e 's|@VERSION@|${final.version}|g' \
          -e "s|@LIBDIR@|$out/${final.sourceLayout.templateDirectory}|g" \
          -e "s|@DOCDIR@|$out/share/doc/happy|g" "$out/share/man/man1/happy.1"
        if grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out"; then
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
    description = "Happy parser generator built from the authored release grammars with native GHC";
    homepage = "https://www.haskell.org/happy/";
    license = lib.licenses.bsd2;
    platforms = [ "x86_64-linux" ];
    mainProgram = "happy";
  };
}
