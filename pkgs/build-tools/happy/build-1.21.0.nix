{
  tvp,
  lib,
  base,
  src,
  version,
  cpphs,
  microhs,
  array,
  containers,
  mtl,
  transformers,
  pretty,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  sourceRoot = provider: "${provider}/${provider.specification.sourceLayout.moduleDirectory}";
  moduleFlags = "-a -i -i. -i${sourceRoot final.array} -i${sourceRoot final.containers} -i${sourceRoot final.mtl} -i${sourceRoot final.transformers} -i${sourceRoot final.pretty} -i${final.microhs}/lib";
  link = name: ''
    ${tools.gcc}/bin/gcc -Wall -O3 -I${final.microhs}/src/runtime -I${final.microhs}/src/runtime/unix \
      ${final.microhs}/src/runtime/main.c ${final.microhs}/src/runtime/eval.c ${name}.c -lm -o ${name}
  '';
in
{
  pname = "happy";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    cpphs
    microhs
    array
    containers
    mtl
    transformers
    pretty
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    templateDirectory = "share/happy";
    moduleDirectory = "lib/happy/compiler";
    grammarDirectory = "share/happy/grammars";
    generatedParserDirectory = "share/happy/generated-parsers";
    generatedSource = "share/happy/generated/happy.c";
    dependencyPaths = "share/happy/source-paths";
  };
  buildFeatures = {
    profile = "native-microhs-source-bootstrap";
    oracleBootstrap = true;
    sourceGenerations = 3;
    completeGenerations = 2;
    authoredCompilerModuleCount = 23;
    compilerModuleCount = 25;
    compatibleBaseAPI = "4.19.1";
    bootstrapParser = "authored-oracle";
    templateFiles = [
      "HappyTemplate.hs"
      "GLR_Base.hs"
      "GLR_Lib.hs"
    ];
    parameterizedRules = true;
    monadicParsers = true;
    attributes = true;
    glr = true;
    portableGlrDebug = true;
    functionParsers = true;
    arrayParsers = true;
    strictParsers = true;
    partialParsers = true;
    multipleParsers = true;
    ghcTargets = true;
    coerceTargets = true;
    parserDebug = true;
    developerDiagnostics = true;
    prettyPrint = true;
    manpage = true;
    documentationSources = true;
    renderedDocumentation = false;
  };
  environment = {
    tools = [
      final.microhs
      final.cpphs
      tools.python
    ];
    libraries = [ ];
  };
  # Retained Haskell source interfaces for compiler/regenerated parser consumers.
  # Native C runtime search paths are finalized independently below.
  runtime.libraries = [
    final.microhs
    final.array
    final.containers
    final.mtl
    final.transformers
    final.pretty
  ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    {
      name = "happy.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run =
        if final.patches == [ ] then
          ":"
        else
          lib.concatMapStringsSep "\n" (
            p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
          ) final.patches;
    }
    (command "happy.authored-source-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}'
      mkdir reconstruction
      cp -r src data doc examples tests reconstruction/
      cp happy.cabal Setup.hs LICENSE README.md ChangeLog.md test.hs reconstruction/
    '')
    (command "happy.oracle-source" ''
      minver='-DMIN_VERSION_base(x,y,z)=((x)<4||(x)==4&&(y)<19||(x)==4&&(y)==19&&(z)<=1)'
      ${tools.python}/bin/python3 -B ${./preprocess.py} compiler-oracle compiler-modules.list ${final.cpphs}/bin/cpphs -D__MHS__=1 "$minver"
    '')
    (command "happy.authored-oracle" (
      ''
        (cd compiler-oracle; MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z ${moduleFlags} Main -o../happy-oracle.c)
      ''
      + link "happy-oracle"
    ))
    (command "happy.fresh-parser-generation" ''
      ./happy-oracle -t "$PWD/data" -ocompiler-raw/Parser/Bootstrapped.hs src/Parser/Bootstrapped.ly
      ./happy-oracle -t "$PWD/data" -ocompiler-raw/AttrGrammarParser.hs src/AttrGrammarParser.ly
      test -s compiler-raw/Parser/Bootstrapped.hs
      test -s compiler-raw/AttrGrammarParser.hs
    '')
    (command "happy.first-complete-source" ''
      minver='-DMIN_VERSION_base(x,y,z)=((x)<4||(x)==4&&(y)<19||(x)==4&&(y)==19&&(z)<=1)'
      ${tools.python}/bin/python3 -B ${./preprocess.py} compiler-first compiler-full-modules.list ${final.cpphs}/bin/cpphs -D__MHS__=1 "$minver" -DHAPPY_BOOTSTRAP
    '')
    (command "happy.first-complete-generator" (
      ''
        (cd compiler-first; MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z ${moduleFlags} Main -o../happy-first.c)
      ''
      + link "happy-first"
    ))
    (command "happy.complete-self-regeneration" ''
      ./happy-first -t "$PWD/data" -ocompiler-raw/Parser/Bootstrapped.hs src/Parser/Bootstrapped.ly
      ./happy-first -t "$PWD/data" -ocompiler-raw/AttrGrammarParser.hs src/AttrGrammarParser.ly
      minver='-DMIN_VERSION_base(x,y,z)=((x)<4||(x)==4&&(y)<19||(x)==4&&(y)==19&&(z)<=1)'
      ${tools.python}/bin/python3 -B ${./preprocess.py} compiler-full compiler-full-modules.list ${final.cpphs}/bin/cpphs -D__MHS__=1 "$minver" -DHAPPY_BOOTSTRAP
    '')
    (command "happy.final-generator" (
      ''
        (cd compiler-full; MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z ${moduleFlags} Main -o../happy-final.c)
      ''
      + link "happy-final"
    ))
    (command "happy.install" ''
      install -Dm755 happy-final "$out/bin/happy"
      install -d "$out/lib/happy" "$out/share/happy/grammars/src/Parser" "$out/share/happy/generated-parsers/compiler-raw/Parser" "$out/share/doc/happy" "$out/share/licenses/happy"
      cp -r compiler-full "$out/${final.sourceLayout.moduleDirectory}"
      cp data/HappyTemplate.hs data/GLR_Base.hs data/GLR_Lib.hs "$out/share/happy/"
      cp src/Parser/Bootstrapped.ly "$out/share/happy/grammars/src/Parser/"
      cp src/AttrGrammarParser.ly "$out/share/happy/grammars/src/"
      cp compiler-raw/Parser/Bootstrapped.hs "$out/share/happy/generated-parsers/compiler-raw/Parser/"
      cp compiler-raw/AttrGrammarParser.hs "$out/share/happy/generated-parsers/compiler-raw/"
      install -Dm644 happy-final.c "$out/${final.sourceLayout.generatedSource}"
      cp -r reconstruction "$out/share/doc/happy/source"
      cp compiler-inventory.json compiler-grammars.json generated-inputs-removed.json compiler-modules.list compiler-full-modules.list "$out/share/doc/happy/"
      cp ${./README.md} "$out/share/doc/happy/TVP.md"
      cp LICENSE "$out/share/licenses/happy/"
      printf '%s\n' '${sourceRoot final.array}' '${sourceRoot final.containers}' '${sourceRoot final.mtl}' '${sourceRoot final.transformers}' '${sourceRoot final.pretty}' '${final.microhs}/lib' > "$out/${final.sourceLayout.dependencyPaths}"
      for template in HappyTemplate.hs GLR_Base.hs GLR_Lib.hs; do
        test -s "$out/share/happy/$template"
      done
    '')
    (steps.split "happy.finalize")
    (outputs.copyArtifacts { })
    {
      name = "happy.manpage";
      tools = [ tools.python ];
      run = ''${tools.python}/bin/python3 -B ${./render-man.py} "$out" '${final.version}' '';
    }
    (outputs.strip { paths = [ "bin" ]; })
    (outputs.rpaths {
      paths = [ "bin" ];
      libraries = [ ];
    })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
        "share/happy"
        "share/man"
      ];
    })
  ];
  meta = {
    description = "Complete Happy parser generator built through its authored Oracle source bootstrap";
    homepage = "https://hackage.haskell.org/package/happy";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "happy";
  };
}
