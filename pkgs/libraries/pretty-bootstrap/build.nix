{
  tvp,
  lib,
  base,
  src,
  version,
  cpphs,
  microhs,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  baseModules = "${final.microhs}/lib";
in
{
  pname = "pretty-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    cpphs
    microhs
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/pretty-bootstrap/src";
    dependencyPaths = "share/pretty-bootstrap/source-paths";
  };
  buildFeatures = {
    profile = "microhs-source-modules";
    moduleCount = 6;
    publicModuleCount = 6;
    annotatedDocuments = true;
    prettyClasses = true;
    renderingModes = [
      "PageMode"
      "ZigZagMode"
      "LeftMode"
      "OneLineMode"
    ];
    semigroupMonoid = true;
    stringInstances = true;
    deepseqInterface = "NFData";
    portableShowEq = true;
    ghcGenericDeriving = false;
  };
  environment = {
    tools = [
      final.cpphs
      tools.python
    ];
    libraries = [ ];
  };
  # The source roots retain the shared base classes, not an ELF or GHC ABI.
  runtime.libraries = [ final.microhs ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "pretty-bootstrap.module-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}'
      test -f ${baseModules}/Control/DeepSeq/Class.hs
    '')
    (command "pretty-bootstrap.reconstruction-source" ''
      mkdir reconstruction
      cp -r src tests bench reconstruction/
      cp pretty.cabal Setup.hs LICENSE README.md CHANGELOG.md reconstruction/
    '')
    {
      name = "pretty-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "pretty-bootstrap.preprocess" ''
      while IFS= read -r source; do
        ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 "$source" -O"$source.preprocessed"
        mv "$source.preprocessed" "$source"
      done < modules.list
    '')
    (command "pretty-bootstrap.install" ''
      install -d "$out/${final.sourceLayout.moduleDirectory}" "$out/share/doc/pretty-bootstrap" "$out/share/licenses/pretty-bootstrap" "$out/share/pretty-bootstrap"
      cp -r src/. "$out/${final.sourceLayout.moduleDirectory}/"
      cp -r reconstruction "$out/share/doc/pretty-bootstrap/source"
      cp pretty.cabal Setup.hs README.md CHANGELOG.md modules.list "$out/share/doc/pretty-bootstrap/"
      cp ${./README.md} "$out/share/doc/pretty-bootstrap/TVP.md"
      cp LICENSE "$out/share/licenses/pretty-bootstrap/"
      printf '%s\n' '${baseModules}' > "$out/${final.sourceLayout.dependencyPaths}"
      while IFS= read -r source; do
        test -f "$out/${final.sourceLayout.moduleDirectory}/''${source#src/}"
      done < modules.list
    '')
    (steps.split "pretty-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      paths = [
        "lib"
        "share/pretty-bootstrap"
      ];
    })
  ];
  meta = {
    description = "Complete pretty source modules for the MicroHs construction profile";
    homepage = "https://hackage.haskell.org/package/pretty";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
