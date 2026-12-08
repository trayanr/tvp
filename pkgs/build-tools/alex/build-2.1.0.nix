{
  tvp,
  lib,
  base,
  src,
  version,
  microhs,
  cpphs,
  happy,
  array,
  containers,
  ghcLexerSource,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  sourceRoot = provider: "${provider}/${provider.specification.sourceLayout.moduleDirectory}";
  moduleFlags = "-a -i -i. -i${sourceRoot final.array} -i${sourceRoot final.containers} -i${final.microhs}/lib";
  link = name: ''
    ${tools.gcc}/bin/gcc -Wall -O3 -I${final.microhs}/src/runtime -I${final.microhs}/src/runtime/unix \
      ${final.microhs}/src/runtime/main.c ${final.microhs}/src/runtime/eval.c ${name}.c -lm -o ${name}
  '';
in
{
  pname = "alex";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    microhs
    cpphs
    happy
    array
    containers
    ghcLexerSource
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    templateDirectory = "share/alex-2.1.0";
    grammarDirectory = "share/alex/grammars";
    generatedScannerDirectory = "share/alex/generated-scanners";
    moduleDirectory = "lib/alex/compiler";
    dependencyPaths = "share/alex/source-paths";
  };
  buildFeatures = {
    profile = "native-microhs-authored-scanner";
    authoredScannerBootstrap = true;
    sourceGenerations = 2;
    completeGenerations = 1;
    compilerModuleCount = 16;
    compatibleBaseAPI = "4.19.1";
    portableTargets = true;
    ghcTargets = true;
    debugTargets = true;
    infoOutput = true;
    latin1 = true;
    longestMatch = true;
    rulePriority = true;
    startCodes = true;
    rightContexts = true;
    userPredicates = true;
    customInput = true;
    wrappers = [
      "basic"
      "posn"
      "monad"
      "gscan"
    ];
    templateFiles = [
      "AlexTemplate"
      "AlexTemplate-ghc"
      "AlexTemplate-debug"
      "AlexTemplate-ghc-debug"
      "AlexWrapper-basic"
      "AlexWrapper-posn"
      "AlexWrapper-monad"
      "AlexWrapper-gscan"
    ];
    documentationSources = true;
    manpage = true;
    renderedDocumentation = false;
  };
  environment = {
    tools = [
      final.microhs
      final.cpphs
      final.happy
      tools.python
    ];
    libraries = [ ];
  };
  # Retain actual Haskell source providers for reconstructed compiler/consumers.
  runtime.libraries = [
    final.microhs
    final.array
    final.containers
  ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    {
      name = "alex.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "alex.authored-source-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' ${./bootstrap/Scan-2.1.0.hs}
      mkdir reconstruction
      cp -r src templates doc examples tests reconstruction/
      cp alex.cabal Setup.lhs LICENSE README ANNOUNCE TODO reconstruction/
    '')
    (command "alex.complete-templates" ''
      ${tools.python}/bin/python3 -B ${./templates.py} ${tools.gcc}/bin/gcc
    '')
    (command "alex.authored-parser" ''
      ${final.happy}/bin/happy -ocompiler-raw/Parser.hs src/Parser.y
      test -s compiler-raw/Parser.hs
    '')
    (command "alex.authored-scanner-stage" (
      ''
        ${tools.python}/bin/python3 -B ${./preprocess.py} compiler-authored ${final.cpphs}/bin/cpphs
        (cd compiler-authored; MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z ${moduleFlags} Main -o../alex-authored.c)
      ''
      + link "alex-authored"
    ))
    (command "alex.fresh-scanner" ''
      mkdir -p generated-scanners/gen1 generated-scanners/gen2
      ./alex-authored -t "$PWD/templates-prepared" -ogenerated-scanners/gen1/Scan.hs src/Scan.x
      cp generated-scanners/gen1/Scan.hs compiler-raw/Scan.hs
    '')
    (command "alex.complete-generator" (
      ''
        ${tools.python}/bin/python3 -B ${./preprocess.py} compiler-full ${final.cpphs}/bin/cpphs
        (cd compiler-full; MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z ${moduleFlags} Main -o../alex-final.c)
      ''
      + link "alex-final"
    ))
    (command "alex.complete-self-regeneration" ''
      ./alex-final -t "$PWD/templates-prepared" -ogenerated-scanners/gen2/Scan.hs src/Scan.x
      test -s generated-scanners/gen2/Scan.hs
    '')
    (command "alex.install" ''
      install -Dm755 alex-final "$out/bin/alex"
      install -d "$out/lib/alex" "$out/share/alex/grammars/src" "$out/share/doc/alex" "$out/share/licenses/alex" "$out/share/alex-2.1.0"
      cp -r compiler-full "$out/${final.sourceLayout.moduleDirectory}"
      cp src/Scan.x src/Parser.y "$out/share/alex/grammars/src/"
      cp -r generated-scanners "$out/${final.sourceLayout.generatedScannerDirectory}"
      cp templates-prepared/* "$out/${final.sourceLayout.templateDirectory}/"
      cp -r reconstruction "$out/share/doc/alex/source"
      cp authored-inventory.json compiler-modules.json "$out/share/doc/alex/"
      cp ${./README.md} "$out/share/doc/alex/TVP.md"
      install -Dm644 ${./bootstrap/Scan-2.1.0.hs} "$out/share/doc/alex/bootstrap/Scan.hs"
      cp ${./bootstrap/README.md} "$out/share/doc/alex/bootstrap/README.md"
      cp LICENSE "$out/share/licenses/alex/LICENSE"
      cp ${./bootstrap/LICENSE.reference} "$out/share/licenses/alex/LICENSE.authored-scanner"
      install -Dm644 alex-final.c "$out/share/alex/generated/alex.c"
      ${tools.python}/bin/python3 -B - "$out" <<'PY'
      from pathlib import Path
      import sys
      target = Path(sys.argv[1]) / 'share/man/man1/alex.1'
      target.parent.mkdir(parents=True, exist_ok=True)
      target.write_text(Path('doc/alex.1.in').read_text())
      PY
      printf '%s\n' '${sourceRoot final.array}' '${sourceRoot final.containers}' '${final.microhs}/lib' > "$out/${final.sourceLayout.dependencyPaths}"
    '')
    (steps.split "alex.finalize")
    (outputs.copyArtifacts { })
    (outputs.strip { paths = [ "bin" ]; })
    (outputs.rpaths {
      paths = [ "bin" ];
      libraries = [ ];
    })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
        "share/alex-2.1.0"
        "share/alex"
        "share/man"
      ];
    })
  ];
  meta = {
    description = "Complete Alex lexer generator built through an authored scanner and fresh self-generation";
    homepage = "https://hackage.haskell.org/package/alex";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "alex";
  };
}
