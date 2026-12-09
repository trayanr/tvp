{
  tvp,
  lib,
  base,
  src,
  version,
  microhs,
  cpphs,
  pretty,
  unregistered,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  prettyModules = "${final.pretty}/${final.pretty.specification.sourceLayout.moduleDirectory}";
  profile = if final.unregistered then "unregistered" else "registered";
  noRegs = lib.optionalString final.unregistered "-DNO_REGS=1";
in
{
  pname = "genapply";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    microhs
    cpphs
    pretty
    unregistered
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.2.2";
    moduleDirectory = "lib/genapply/compiler";
    dependencyPaths = "share/genapply/source-paths";
    referenceDirectory = "share/genapply";
  };
  buildFeatures = {
    inherit profile;
    versionIdentity = "ghc-source-bundle";
    compilerModuleCount = 1;
    target = "x86_64-linux-lp64";
    targetFacts = "selected-native-C-compiler";
    registerMapping = "original-MachRegs.h";
    noRegs = final.unregistered;
    realRegisterMacrosOverridden = false;
    applyEntryCount = 14;
    stackApplyEntryCount = 22;
    stackSaveEntryCount = 22;
    argumentRepresentations = [
      "N"
      "P"
      "V"
      "F"
      "D"
      "L"
    ];
    indexedTables = [
      "stg_ap_stack_entries"
      "stg_stack_save_entries"
      "stg_arg_bitmaps"
    ];
    freshReferenceGeneration = true;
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
      final.pretty
    ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    {
      name = "genapply.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "genapply.configure-target" ''
      ${final.runtime.compiler}/bin/gcc -Wall -O3 ${noRegs} -Ighc/includes ${./configure.c} -otarget-probe
      ./target-probe > ghc/includes/config.h
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' '${profile}' ${final.runtime.compiler}/bin/gcc
      mkdir reconstruction
      cp -r ghc/utils/genapply reconstruction/
      cp ghc/LICENSE ghc/VERSION reconstruction/
    '')
    (command "genapply.native-source" ''
      mkdir compiler-prepared
      (cd ghc/utils/genapply; ${final.cpphs}/bin/cpphs --noline --strip -D__MHS__=1 ${noRegs} GenApply.hs -O../../../compiler-prepared/Main.hs)
    '')
    (command "genapply.native-generator" ''
      (cd compiler-prepared; MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z -a -i -i. -i${prettyModules} -i${final.microhs}/lib Main -o../genapply.c)
      ${final.runtime.compiler}/bin/gcc -Wall -O3 -I${final.microhs}/src/runtime -I${final.microhs}/src/runtime/unix \
        ${final.microhs}/src/runtime/main.c ${final.microhs}/src/runtime/eval.c genapply.c -lm -o genapply
      # Fresh source output for this exact configured profile, never archived RTS code.
      ./genapply > AutoApply.hc
    '')
    (command "genapply.install" ''
      install -Dm755 genapply "$out/bin/genapply"
      install -d "$out/lib/genapply" "$out/share/doc/genapply" "$out/share/genapply" "$out/share/licenses/genapply"
      cp -r compiler-prepared "$out/${final.sourceLayout.moduleDirectory}"
      cp -r reconstruction "$out/share/doc/genapply/source"
      cp source-inventory.json "$out/share/doc/genapply/"
      cp ${./README.md} "$out/share/doc/genapply/TVP.md"
      cp ghc/LICENSE "$out/share/licenses/genapply/LICENSE"
      cp ghc/includes/config.h ghc/includes/MachRegs.h ghc/includes/StgFun.h ghc/rts/Apply.h "$out/share/genapply/"
      install -Dm644 genapply.c "$out/share/genapply/generated/genapply.c"
      install -Dm644 AutoApply.hc "$out/share/genapply/generated/AutoApply.hc"
      printf '%s\n' '${prettyModules}' '${final.microhs}/lib' > "$out/${final.sourceLayout.dependencyPaths}"
    '')
    (steps.split "genapply.finalize")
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
        "share/genapply"
      ];
    })
  ];
  meta = {
    description = "Complete authored GHC RTS apply generator with actual target headers and Pretty provider";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "genapply";
  };
}
