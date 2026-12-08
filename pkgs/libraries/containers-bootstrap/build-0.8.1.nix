{
  tvp,
  lib,
  base,
  src,
  version,
  cpphs,
  array,
  microhs,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  arrayModules = "${final.array}/${final.array.specification.sourceLayout.moduleDirectory}";
  baseModules = "${final.microhs}/lib";
in
{
  pname = "containers-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    cpphs
    array
    microhs
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/containers-bootstrap/src";
    dependencyPaths = "share/containers-bootstrap/source-paths";
  };
  buildFeatures = {
    profile = "microhs-source-modules";
    moduleCount = 38;
    publicModuleCount = 31;
    compatibleBaseAPI = "4.19.1";
    deepseqInterfaces = [
      "NFData"
      "NFData1"
      "NFData2"
    ];
    mapsAndSets = true;
    sequencesTreesGraphs = true;
    setMerge = true;
    portableData = true;
    sequenceStrings = true;
    graphBackend = "portable-microhs";
  };
  environment = {
    tools = [
      final.cpphs
      tools.python
    ];
    libraries = [ ];
  };
  # Haskell source providers, not an ELF ABI or stock deepseq version claim.
  runtime.libraries = [
    final.array
    final.microhs
  ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "containers-bootstrap.module-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' ${./manifests/0.8.1.json}
      test -f ${arrayModules}/Data/Array.hs
      test -f ${baseModules}/Control/DeepSeq/Class.hs
      test -f ${final.microhs}/src/runtime/MachDeps.h
    '')
    (command "containers-bootstrap.reconstruction-source" ''
      mkdir reconstruction
      cp -r src include reconstruction/
      cp containers.cabal Setup.hs LICENSE changelog.md mkappend.hs reconstruction/
    '')
    {
      name = "containers-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "containers-bootstrap.preprocess" ''
      # An actual qualified base interface, not the MicroHs compiler version.
      minver='-DMIN_VERSION_base(x,y,z)=((x)<4||(x)==4&&(y)<19||(x)==4&&(y)==19&&(z)<=1)'
      while IFS= read -r source; do
        ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 "$minver" -Iinclude -I${final.microhs}/src/runtime \
          "$source" -O"$source.preprocessed"
        mv "$source.preprocessed" "$source"
      done < modules.list
    '')
    (command "containers-bootstrap.install" ''
      install -d "$out/${final.sourceLayout.moduleDirectory}" "$out/share/doc/containers-bootstrap" "$out/share/licenses/containers-bootstrap" "$out/share/containers-bootstrap"
      cp -r src/. "$out/${final.sourceLayout.moduleDirectory}/"
      cp -r include "$out/lib/containers-bootstrap/"
      cp -r reconstruction "$out/share/doc/containers-bootstrap/source"
      cp containers.cabal Setup.hs changelog.md modules.list "$out/share/doc/containers-bootstrap/"
      cp ${./README.md} "$out/share/doc/containers-bootstrap/TVP.md"
      cp LICENSE "$out/share/licenses/containers-bootstrap/"
      printf '%s\n' '${arrayModules}' '${baseModules}' > "$out/${final.sourceLayout.dependencyPaths}"
      while IFS= read -r source; do
        test -f "$out/${final.sourceLayout.moduleDirectory}/''${source#src/}"
      done < modules.list
    '')
    (steps.split "containers-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      paths = [
        "lib"
        "share/containers-bootstrap"
      ];
    })
  ];
  meta = {
    description = "Complete containers source modules for the MicroHs construction profile";
    homepage = "https://hackage.haskell.org/package/containers";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
