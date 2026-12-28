# Complete native1.19.12 source era. Original gen-happy-sdist now uses cpphs;
# the official Git tag owns the authored grammars omitted from its Hackage sdist.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  mtl,
  bootstrapHappy,
  cpphs,
  gmp,
  upstreamRevision,
  releaseComparisonSource,
  ghcParserSource,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  mtlDatabase = "${final.mtl}/${final.mtl.specification.sourceLayout.packageDatabase}";
in
{
  pname = "happy";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    mtl
    bootstrapHappy
    cpphs
    gmp
    upstreamRevision
    releaseComparisonSource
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
    profile = "native-ghc80-authored-release";
    nativeGhc = true;
    sourceGenerations = 2;
    authoredReleaseRevision = final.upstreamRevision;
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
    smallBaseFlag = "deprecated upstream no-op";
    ghcParserCompatibility = "8.8.4";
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
    platformDocumentationRestriction = "Upstream Windows CHM/HxS targets need hhc/Hxcomp, unavailable on native x86_64 GNU/Linux. Source documentation and substituted manpage are installed.";
  };
  environment = {
    tools = [
      final.ghc
      final.bootstrapHappy
      final.cpphs
      tools.python
      tools.grep
      tools.sed
      tools.findutils
      tools.diffutils
      tools.gnutar
      tools.gzip
    ];
    libraries = [ final.gmp ];
  };
  # -static selects the native Haskell library way, not a fully static libc.
  # GHC/mtl are build providers; the executable's GMP runtime remains explicit.
  runtime = {
    shell = tools.bash;
    libraries = [ final.gmp ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "happy.authored-release-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      mkdir -p "$HOME" "$TMPDIR"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      test -s src/Parser.ly
      test -s src/AttrGrammarParser.ly
      test ! -e src/Parser.hs
      test ! -e src/AttrGrammarParser.hs
      test -z "$(find . -type f \( -name '*.o' -o -name '*.hi' -o -name '*.a' -o -name '*.so' \) -print)"
      mkdir .hackage-reference shipped
      ${tools.gnutar}/bin/tar -xzf ${final.releaseComparisonSource} -C .hackage-reference --strip-components=1
      ${tools.python}/bin/python3 -B - <<'PY'
      from pathlib import Path
      import hashlib, json
      root = Path.cwd()
      reference = root / '.hackage-reference'
      common = []
      for path in sorted(reference.rglob('*')):
          if not path.is_file():
              continue
          relative = path.relative_to(reference)
          original = root / relative
          if original.is_file():
              assert original.read_bytes() == path.read_bytes(), str(relative)
              common.append({'path': str(relative), 'sha256': hashlib.sha256(path.read_bytes()).hexdigest()})
      assert len(common) == 124, len(common)
      (root / 'release-source-agreement.json').write_text(json.dumps(common, indent=2) + '\n')
      PY
      # The sdist's generated products identify1.19.10. Retain them only as
      # comparison/provenance; every compiled parser comes from authored input.
      for parser in Parser AttrGrammarParser; do
        cp ".hackage-reference/src/$parser.hs" "shipped/$parser.hs"
        grep -F -- '-- parser produced by Happy Version 1.19.10' "shipped/$parser.hs" >&2
      done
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
    (command "happy.release-templates" ''
      export LC_ALL=C LANG=C TZ=UTC0
      ${tools.python}/bin/python3 -B ${./templates-1.19.12.py} ${final.cpphs}/bin/cpphs
      for template in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do test -s "data/$template"; done
    '')
    (command "happy.native-generations" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      for parser in Parser AttrGrammarParser; do
        ${final.bootstrapHappy}/bin/happy -o"src/$parser.hs" "src/$parser.ly"
      done
      build() {
        generation=$1
        mkdir "obj-$generation"
        (
          cd src
          ${final.ghc}/bin/ghc --make -j"$NIX_BUILD_CORES" -v0 -static -cpp -DDEBUG -XMagicHash -XFlexibleContexts -O \
            -no-user-package-db -package-db '${mtlDatabase}' -hide-all-packages \
            -package base -package array -package containers -package mtl -i. \
            -odir "../obj-$generation" -hidir "../obj-$generation" Main.lhs -o "../happy-$generation"
        )
      }
      regenerate() {
        generation=$1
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
      printf '%s\n' 'Happy1.19.12: native authored-parser fixed point verified' >&2
    '')
    (command "happy.install" ''
      install -Dm755 happy-2 "$out/${final.sourceLayout.nativeExecutable}"
      install -d "$out/share/happy/grammars/src" "$out/share/happy/generated-parsers/gen1" \
        "$out/share/happy/generated-parsers/gen2" "$out/share/doc/happy" "$out/share/licenses/happy"
      for template in ${lib.concatStringsSep " " final.buildFeatures.templateFiles}; do cp "data/$template" "$out/share/happy/"; done
      cp src/Parser.ly src/AttrGrammarParser.ly "$out/share/happy/grammars/src/"
      cp gen1/*.hs "$out/share/happy/generated-parsers/gen1/"
      cp gen2/*.hs "$out/share/happy/generated-parsers/gen2/"
      cp -r shipped "$out/share/happy/generated-parsers/"
      cp source-inputs.sha256 release-source-agreement.json template-agreement.json "$out/share/doc/happy/"
      cp -r src templates examples tests doc gen-happy-sdist "$out/share/doc/happy/"
      cp Setup.hs happy.cabal README.md CHANGES "$out/share/doc/happy/"
      cp ${./README-native-1.19.12.md} "$out/share/doc/happy/TVP.md"
      cp LICENSE "$out/share/licenses/happy/LICENSE"
      install -Dm644 doc/happy.1.in "$out/share/man/man1/happy.1"
    '')
    (steps.split "happy.finalize")
    (outputs.copyArtifacts { })
    (steps.command
      {
        cwd = ".";
        environment.tools = [
          final.cpphs
          tools.python
          tools.patch
        ];
      }
      "happy.glr-target-comparisons"
      ''
        ${tools.python}/bin/python3 -B ${./finalize-glr-1.19.12.py} \
          "$out" ${final.cpphs}/bin/cpphs ${tools.patch}/bin/patch \
          ${./patches/0018-defer-glr-primops-1.19.12.patch}
        cp ${./README-glr-compatibility-1.19.12.md} "$out/share/doc/happy/GLR-compatibility.md"
        cat ${./README-glr-compatibility-1.19.12.md} >> "$out/share/doc/happy/TVP.md"
      ''
    )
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
    description = "Complete native Happy1.19.12 with authored source fixed point, pretty grammars and portable/GHC/GLR backends";
    homepage = "https://www.haskell.org/happy/";
    license = lib.licenses.bsd2;
    platforms = [ "x86_64-linux" ];
    mainProgram = "happy";
  };
}
