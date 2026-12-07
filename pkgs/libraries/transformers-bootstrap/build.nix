{
  tvp,
  lib,
  base,
  src,
  version,
  cpphs,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "transformers-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    cpphs
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout.moduleDirectory = "lib/transformers-bootstrap/src";
  buildFeatures = {
    profile = "microhs-source-modules";
    moduleCount = 24;
    compatibleBaseAPI = "4.19.1";
    strictLazyAndCPS = true;
    dataReflection = true;
    genericRepresentations = false;
  };
  environment = {
    tools = [
      final.cpphs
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
      name = "transformers-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "transformers-bootstrap.module-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} .
    '')
    (command "transformers-bootstrap.reconstruction-source" ''
      mkdir reconstruction
      cp -r Control Data legacy reconstruction/
      cp transformers.cabal Setup.hs LICENSE reconstruction/
    '')
    (command "transformers-bootstrap.preprocess" ''
      # This qualifies API selections, not a GHC/base package version or ABI.
      minver='-DMIN_VERSION_base(x,y,z)=((x)<4||(x)==4&&(y)<19||(x)==4&&(y)==19&&(z)<=1)'
      while IFS= read -r source; do
        ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 "$minver" "$source" -O"$source.preprocessed"
        mv "$source.preprocessed" "$source"
      done < modules.list
    '')
    (command "transformers-bootstrap.install" ''
      install -d "$out/lib/transformers-bootstrap/src" "$out/share/doc/transformers-bootstrap" "$out/share/licenses/transformers-bootstrap"
      cp -r Control Data "$out/lib/transformers-bootstrap/src/"
      cp -r images "$out/share/doc/transformers-bootstrap/"
      cp -r reconstruction "$out/share/doc/transformers-bootstrap/source"
      cp transformers.cabal changelog modules.list "$out/share/doc/transformers-bootstrap/"
      cp ${./README.md} "$out/share/doc/transformers-bootstrap/TVP.md"
      cp LICENSE "$out/share/licenses/transformers-bootstrap/"
      while IFS= read -r source; do
        test -f "$out/${final.sourceLayout.moduleDirectory}/$source"
      done < modules.list
    '')
    (steps.split "transformers-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths { paths = [ "lib" ]; })
  ];
  meta = {
    description = "Complete portable transformer source modules for the MicroHs compiler construction profile";
    homepage = "https://hackage.haskell.org/package/transformers";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
