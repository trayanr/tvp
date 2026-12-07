{
  tvp,
  lib,
  base,
  src,
  version,
  microhs,
  polyparse,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  moduleFlags = "-a -i -i. -i${final.microhs}/cpphscompat -i${final.polyparse}/${final.polyparse.specification.sourceLayout.moduleDirectory} -i${final.microhs}/lib";
  link = name: ''
    ${tools.gcc}/bin/gcc -Wall -O3 -I${final.microhs}/src/runtime -I${final.microhs}/src/runtime/unix \
      ${final.microhs}/src/runtime/main.c ${final.microhs}/src/runtime/eval.c ${name}.c -lm -o ${name}
  '';
in
{
  pname = "cpphs";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    microhs
    polyparse
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/cpphs/src";
    generatedSource = "share/cpphs/generated/cpphs2.c";
  };
  buildFeatures = {
    profile = "native-and-microhs-source-library";
    sourceGenerations = 2;
    libraryModuleCount = 11;
    haskellAndText = true;
    ansiAndTraditional = true;
    literate = true;
    dateAndTime = true;
  };
  environment = {
    tools = [
      final.microhs
      tools.python
    ];
    libraries = [ ];
  };
  runtime.libraries = [ ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    {
      name = "cpphs.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "cpphs.module-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} .
    '')
    (command "cpphs.first-generation" (
      ''
        ${final.microhs}/bin/mhs -z ${moduleFlags} cpphs.hs -ocpphs1.c
      ''
      + link "cpphs1"
    ))
    (command "cpphs.self-preprocessed-generation" (
      ''
        MHSCPPHS="$PWD/cpphs1" ${final.microhs}/bin/mhs -z -XCPP ${moduleFlags} cpphs.hs -ocpphs2.c
      ''
      + link "cpphs2"
    ))
    (command "cpphs.install" ''
      install -Dm755 cpphs2 "$out/bin/cpphs"
      install -d "$out/lib/cpphs/src" "$out/share/doc/cpphs" "$out/share/licenses/cpphs"
      cp cpphs.hs cpphs.cabal "$out/lib/cpphs/src/"
      cp -r Language "$out/lib/cpphs/src/"
      install -Dm644 cpphs2.c "$out/${final.sourceLayout.generatedSource}"
      cp README CHANGELOG docs/index.html modules.list "$out/share/doc/cpphs/"
      cp ${./README.md} "$out/share/doc/cpphs/TVP.md"
      install -Dm644 docs/cpphs.1 "$out/share/man/man1/cpphs.1"
      cp LICENCE-GPL LICENCE-LGPL LICENCE-commercial "$out/share/licenses/cpphs/"
      cp ${./patches/LICENSE} "$out/share/licenses/cpphs/reference-BSD3"
    '')
    (steps.split "cpphs.finalize")
    (outputs.copyArtifacts { })
    (outputs.strip { paths = [ "bin" ]; })
    (outputs.rpaths {
      paths = [ "bin" ];
      libraries = final.runtime.libraries;
    })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
      ];
    })
  ];
  meta = {
    description = "Source-built Haskell-aware C preprocessor and complete MicroHs library sources";
    homepage = "https://hackage.haskell.org/package/cpphs";
    license = [
      lib.licenses.gpl2Only
      lib.licenses.lgpl21Only
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "cpphs";
  };
}
