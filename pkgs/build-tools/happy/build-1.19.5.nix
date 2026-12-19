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
  bootstrapHappy,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  modulePath = provider: "${provider}/${provider.specification.sourceLayout.moduleDirectory}";
  providers = [
    final.array
    final.containers
    final.mtl
    final.transformers
    final.pretty
  ];
  providerFlags = lib.concatStringsSep " " (map (provider: "-i${modulePath provider}") providers);
  compile = stage: name: ''
    MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z -a -i -i${stage} ${providerFlags} -i${final.microhs}/lib Main -o${name}.c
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
    bootstrapHappy
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/happy/compiler";
    templateDirectory = "share/happy";
    grammarDirectory = "share/happy/grammars";
    generatedParserDirectory = "share/happy/generated-parsers";
    generatedSource = "share/happy/generated/happy.c";
    dependencyPaths = "share/happy/source-paths";
  };
  buildFeatures = {
    profile = "native-microhs-source-bootstrap";
    sourceGenerations = 2;
    oracleBootstrap = false;
    completeGenerations = 2;
    authoredCompilerModuleCount = 16;
    compilerModuleCount = 18;
    compatibleBaseAPI = "4.19.1";
    bootstrapParser = "declared-source-built-happy";
    functionParsers = true;
    arrayParsers = true;
    strictParsers = true;
    glr = true;
    attributes = true;
    parameterizedRules = true;
    monadicParsers = true;
    partialParsers = true;
    multipleParsers = true;
    ghcTargets = true;
    coerceTargets = true;
    parserDebug = true;
    portableGlrDebug = true;
    developerDiagnostics = true;
    prettyPrint = false;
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
    documentationSources = true;
    manpage = true;
    renderedDocumentation = false;
  };
  environment = {
    tools = [
      final.cpphs
      final.microhs
      final.bootstrapHappy
      tools.python
    ];
    libraries = [ ];
  };
  # Retained compiler and generated-consumer Haskell interfaces, not ELF ABIs.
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
    (command "happy.authored-source-preservation" ''
      # The only compiler parser seed in this archive is under dist, which is
      # deliberately omitted. Preserve pristine authored inputs before patches.
      test ! -f src/Parser.hs
      test ! -f src/AttrGrammarParser.hs
      mkdir reconstruction
      cp -r src templates doc examples tests reconstruction/
      cp happy.cabal Setup.lhs LICENSE README CHANGES ANNOUNCE TODO Makefile test.hs reconstruction/
    '')
    {
      name = "happy.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "happy.authored-source-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}'
      test ! -e dist
      test ! -f compiler-raw/Parser.hs
      test ! -f compiler-raw/AttrGrammarParser.hs
      test -f ${modulePath final.array}/Data/Array.hs
      test -f ${modulePath final.containers}/Data/Map.hs
      test -f ${modulePath final.mtl}/Control/Monad/Except.hs
      test -f ${modulePath final.pretty}/Text/PrettyPrint.hs
    '')
    (command "happy.complete-templates" ''
      ${tools.python}/bin/python3 -B ${./templates-1.19.5.py} . prepared-templates ${final.cpphs}/bin/cpphs
    '')
    (command "happy.source-built-bootstrap-parsers" ''
      ${final.bootstrapHappy}/bin/happy -t${final.bootstrapHappy}/${final.bootstrapHappy.specification.sourceLayout.templateDirectory} \
        -ocompiler-raw/Parser.hs src/Parser.ly
      ${final.bootstrapHappy}/bin/happy -t${final.bootstrapHappy}/${final.bootstrapHappy.specification.sourceLayout.templateDirectory} \
        -ocompiler-raw/AttrGrammarParser.hs src/AttrGrammarParser.ly
      test -s compiler-raw/Parser.hs
      test -s compiler-raw/AttrGrammarParser.hs
    '')
    (command "happy.first-generation-preprocess" ''
      minver='-DMIN_VERSION_base(x,y,z)=((x)<4||(x)==4&&(y)<19||(x)==4&&(y)==19&&(z)<=1)'
      ${tools.python}/bin/python3 -B ${./preprocess.py} full-first compiler-full-modules.list ${final.cpphs}/bin/cpphs \
        -D__MHS__=1 "$minver" -DDEBUG
    '')
    (command "happy.first-generation" (compile "full-first" "happy-first"))
    (command "happy.self-generated-parsers" ''
      ./happy-first -tprepared-templates -ocompiler-raw/Parser.hs src/Parser.ly
      ./happy-first -tprepared-templates -ocompiler-raw/AttrGrammarParser.hs src/AttrGrammarParser.ly
      test -s compiler-raw/Parser.hs
      test -s compiler-raw/AttrGrammarParser.hs
    '')
    (command "happy.second-generation-preprocess" ''
      minver='-DMIN_VERSION_base(x,y,z)=((x)<4||(x)==4&&(y)<19||(x)==4&&(y)==19&&(z)<=1)'
      ${tools.python}/bin/python3 -B ${./preprocess.py} full-second compiler-full-modules.list ${final.cpphs}/bin/cpphs \
        -D__MHS__=1 "$minver" -DDEBUG
    '')
    (command "happy.second-generation" (compile "full-second" "happy-second"))
    (command "happy.install" ''
      install -Dm755 happy-second "$out/bin/happy"
      install -d "$out/${final.sourceLayout.moduleDirectory}" "$out/${final.sourceLayout.templateDirectory}" \
        "$out/${final.sourceLayout.grammarDirectory}/src" "$out/${final.sourceLayout.generatedParserDirectory}/compiler-raw" \
        "$out/share/doc/happy" "$out/share/licenses/happy"
      cp -r full-second/. "$out/${final.sourceLayout.moduleDirectory}/"
      cp -r prepared-templates/. "$out/${final.sourceLayout.templateDirectory}/"
      cp src/Parser.ly src/AttrGrammarParser.ly "$out/${final.sourceLayout.grammarDirectory}/src/"
      cp compiler-raw/Parser.hs compiler-raw/AttrGrammarParser.hs "$out/${final.sourceLayout.generatedParserDirectory}/compiler-raw/"
      install -Dm644 happy-second.c "$out/${final.sourceLayout.generatedSource}"
      cp -r reconstruction "$out/share/doc/happy/source"
      cp compiler-modules.list compiler-full-modules.list compiler-inventory.json compiler-grammars.json generated-inputs-removed.json "$out/share/doc/happy/"
      cp ${./README.md} "$out/share/doc/happy/TVP.md"
      cp LICENSE "$out/share/licenses/happy/"
      printf '%s\n' ${
        lib.concatMapStringsSep " " (provider: "'${modulePath provider}'") providers
      } '${final.microhs}/lib' \
        > "$out/${final.sourceLayout.dependencyPaths}"
    '')
    (steps.split "happy.finalize")
    (outputs.copyArtifacts { })
    {
      name = "happy.manpage";
      tools = [ tools.python ];
      run = ''
        ${tools.python}/bin/python3 -B ${./render-man.py} "$out" '${final.version}'
      '';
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
    description = "Complete Happy parser generator built through authored Haskell sources";
    homepage = "https://hackage.haskell.org/package/happy";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "happy";
  };
}
