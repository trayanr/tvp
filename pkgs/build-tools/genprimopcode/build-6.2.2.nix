{
  tvp,
  lib,
  base,
  src,
  version,
  microhs,
  cpphs,
  parsec,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  parsecModules = "${final.parsec}/${final.parsec.specification.sourceLayout.moduleDirectory}";
in
{
  pname = "genprimopcode";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    microhs
    cpphs
    parsec
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.2.2";
    moduleDirectory = "lib/genprimopcode/compiler";
    dependencyPaths = "share/genprimopcode/source-paths";
    referenceDirectory = "share/genprimopcode";
  };
  buildFeatures = {
    profile = "native-microhs-source-bootstrap";
    versionIdentity = "ghc-source-bundle";
    compilerModuleCount = 1;
    parser = "parsec-2.1.0.1";
    generatorModes = [
      "--data-decl"
      "--has-side-effects"
      "--out-of-line"
      "--commutable"
      "--needs-wrapper"
      "--can-fail"
      "--strictness"
      "--usage"
      "--primop-primop-info"
      "--primop-tag"
      "--primop-list"
      "--make-haskell-wrappers"
      "--make-latex-doc"
    ];
    attributeDefaultsAndOverrides = true;
    originalParserAndSanityChecks = true;
    typeAndNameEncoding = true;
    latexDocumentationGeneration = true;
    documentationSources = true;
  };
  environment = {
    tools = [
      final.microhs
      final.cpphs
      tools.python
    ];
    libraries = [ ];
  };
  # Installed compiler sources retain their actual Haskell module providers.
  runtime = {
    compiler = tools.gcc;
    libraries = [
      final.microhs
      final.parsec
    ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    {
      name = "genprimopcode.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "genprimopcode.authored-source-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}'
      mkdir reconstruction
      cp -r ghc/utils/genprimopcode reconstruction/
      cp ghc/LICENSE ghc/VERSION ghc/compiler/prelude/PrimOp.lhs reconstruction/
    '')
    (command "genprimopcode.native-source" ''
      mkdir compiler-prepared
      ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 compiler-raw/Main.hs -Ocompiler-prepared/Main.hs
    '')
    (command "genprimopcode.native-generator" ''
      (cd compiler-prepared; MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z -a -i -i. -i${parsecModules} -i${final.microhs}/lib Main -o../genprimopcode.c)
      ${final.runtime.compiler}/bin/gcc -Wall -O3 -I${final.microhs}/src/runtime -I${final.microhs}/src/runtime/unix \
        ${final.microhs}/src/runtime/main.c ${final.microhs}/src/runtime/eval.c genprimopcode.c -lm -o genprimopcode
    '')
    (command "genprimopcode.install" ''
      install -Dm755 genprimopcode "$out/bin/genprimopcode"
      install -d "$out/lib/genprimopcode" "$out/share/doc/genprimopcode" "$out/share/genprimopcode" "$out/share/licenses/genprimopcode"
      cp -r compiler-prepared "$out/${final.sourceLayout.moduleDirectory}"
      cp -r reconstruction "$out/share/doc/genprimopcode/source"
      cp source-inventory.json "$out/share/doc/genprimopcode/"
      cp ${./README.md} "$out/share/doc/genprimopcode/TVP.md"
      cp ghc/LICENSE "$out/share/licenses/genprimopcode/LICENSE"
      cp ghc/compiler/prelude/primops.txt.pp ghc/includes/MachDeps.h "$out/share/genprimopcode/"
      install -Dm644 genprimopcode.c "$out/share/genprimopcode/generated/genprimopcode.c"
      printf '%s\n' '${parsecModules}' '${final.microhs}/lib' > "$out/${final.sourceLayout.dependencyPaths}"
    '')
    (steps.split "genprimopcode.finalize")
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
        "share/genprimopcode"
      ];
    })
  ];
  meta = {
    description = "Complete authored GHC primitive-operation generator built from source with actual Parsec";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "genprimopcode";
  };
}
