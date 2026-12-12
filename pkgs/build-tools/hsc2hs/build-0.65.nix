{
  tvp,
  lib,
  base,
  src,
  version,
  microhs,
  cpphs,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "hsc2hs";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    microhs
    cpphs
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.2.2";
    templateDirectory = "share/hsc2hs";
    moduleDirectory = "lib/hsc2hs/compiler";
  };
  buildFeatures = {
    profile = "native-microhs-source-bootstrap";
    compatibleBaseAPI = "4.19.1";
    compilerModuleCount = 2;
    customTemplates = true;
    compilerAndLinkerOverrides = true;
    flagAndHeaderInjection = true;
    multipleInputs = true;
    noCompile = true;
    verbose = true;
    cpp = true;
    abiConstantsAndTypes = true;
    structAccessors = true;
    enumNames = true;
    customLetMacros = true;
    generatedCAndHeaders = true;
    sourcePositions = true;
    sourceEncoding = "UTF-8";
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
  runtime = {
    compiler = tools.gcc;
    linker = tools.gcc;
    shell = tools.bash;
    libraries = [ final.microhs ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    {
      name = "hsc2hs.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "hsc2hs.authored-source-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' ${final.runtime.compiler}/bin/gcc ${final.microhs}/src/runtime
      mkdir reconstruction
      cp -r ghc/utils/hsc2hs reconstruction/
      cp ghc/LICENSE ghc/docs/users_guide/utils.sgml reconstruction/
      cp ghc/docs/users_guide/users_guide.sgml reconstruction/
    '')
    (command "hsc2hs.native-source" ''
      mkdir compiler-prepared
      for module in Main Config; do
        ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 "compiler-raw/$module.hs" -O"compiler-prepared/$module.hs"
      done
    '')
    (command "hsc2hs.native-generator" ''
      (cd compiler-prepared; MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z -a -i -i. -i${final.microhs}/lib Main -o../hsc2hs.c)
      ${final.runtime.compiler}/bin/gcc -Wall -O3 -I${final.microhs}/src/runtime -I${final.microhs}/src/runtime/unix \
        ${final.microhs}/src/runtime/main.c ${final.microhs}/src/runtime/eval.c hsc2hs.c -lm -o hsc2hs-bin
    '')
    (command "hsc2hs.install" ''
      install -Dm755 hsc2hs-bin "$out/libexec/hsc2hs-bin"
      install -d "$out/bin" "$out/lib/hsc2hs" "$out/share/doc/hsc2hs" "$out/share/hsc2hs" "$out/share/licenses/hsc2hs"
      cp -r compiler-prepared "$out/${final.sourceLayout.moduleDirectory}"
      cp ghc/utils/hsc2hs/template-hsc.h "$out/share/hsc2hs/"
      cp -r reconstruction "$out/share/doc/hsc2hs/source"
      cp source-inventory.json "$out/share/doc/hsc2hs/"
      cp ${./README.md} "$out/share/doc/hsc2hs/TVP.md"
      cp ghc/LICENSE "$out/share/licenses/hsc2hs/LICENSE"
      install -Dm644 hsc2hs.c "$out/share/hsc2hs/generated/hsc2hs.c"
      ${tools.python}/bin/python3 -B - ${./wrapper.sh} "$out/bin/hsc2hs" ${tools.bash} ${tools.coreutils} <<'PY'
      from pathlib import Path
      import sys
      source, target, bash, coreutils = sys.argv[1:]
      text = Path(source).read_text()
      for key, value in {'@COREUTILS@': coreutils}.items():
          text = text.replace(key, value)
      assert '@COREUTILS@' not in text
      Path(target).write_text('#!' + bash + '/bin/bash\n' + text)
      Path(target).chmod(0o755)
      PY
    '')
    (steps.split "hsc2hs.finalize")
    (outputs.copyArtifacts { })
    (outputs.strip { paths = [ "libexec" ]; })
    (outputs.rpaths {
      paths = [ "libexec" ];
      libraries = [ ];
    })
    (outputs.checkPaths {
      paths = [
        "bin"
        "libexec"
        "lib"
        "share/hsc2hs"
      ];
    })
  ];
  meta = {
    description = "Historical hsc2hs source generator built with MicroHs and actual declared C ABI providers";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "hsc2hs";
  };
}
