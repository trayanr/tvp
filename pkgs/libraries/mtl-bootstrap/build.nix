{
  tvp,
  lib,
  base,
  src,
  version,
  cpphs,
  transformers,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  transformerModules = "${final.transformers}/${final.transformers.specification.sourceLayout.moduleDirectory}";
in
{
  pname = "mtl-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    cpphs
    transformers
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/mtl-bootstrap/src";
    dependencyPaths = "share/mtl-bootstrap/source-paths";
  };
  buildFeatures = {
    profile = "microhs-source-modules";
    moduleCount = 24;
    compatibleBaseAPI = "4.19.1";
    transformersAPI = "0.6.3.0";
    strictLazyAndCPS = true;
    accumSelectAndProduct = true;
  };
  environment = {
    tools = [
      final.cpphs
      tools.python
    ];
    libraries = [ ];
  };
  # This is an installed Haskell source dependency, not an ELF ABI claim.
  # Its recorded module path keeps the actual provider in the output closure.
  runtime.libraries = [ final.transformers ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "mtl-bootstrap.module-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} .
      test -f ${transformerModules}/Control/Monad/Trans/Class.hs
    '')
    (command "mtl-bootstrap.reconstruction-source" ''
      mkdir reconstruction
      cp -r Control reconstruction/
      cp mtl.cabal Setup.hs LICENSE README.markdown CHANGELOG.markdown reconstruction/
    '')
    (command "mtl-bootstrap.preprocess" ''
      # Fixed construction API, not a GHC/base package version or ABI claim.
      minver='-DMIN_VERSION_transformers(x,y,z)=((x)<0||(x)==0&&(y)<6||(x)==0&&(y)==6&&(z)<=3)'
      while IFS= read -r source; do
        ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 "$minver" "$source" -O"$source.preprocessed"
        mv "$source.preprocessed" "$source"
      done < modules.list
    '')
    (command "mtl-bootstrap.install" ''
      install -d "$out/lib/mtl-bootstrap/src" "$out/share/doc/mtl-bootstrap" "$out/share/licenses/mtl-bootstrap" "$out/share/mtl-bootstrap"
      cp -r Control "$out/lib/mtl-bootstrap/src/"
      cp -r reconstruction "$out/share/doc/mtl-bootstrap/source"
      cp mtl.cabal Setup.hs README.markdown CHANGELOG.markdown modules.list "$out/share/doc/mtl-bootstrap/"
      cp ${./README.md} "$out/share/doc/mtl-bootstrap/TVP.md"
      cp LICENSE "$out/share/licenses/mtl-bootstrap/"
      printf '%s\n' '${transformerModules}' > "$out/${final.sourceLayout.dependencyPaths}"
      while IFS= read -r source; do
        test -f "$out/${final.sourceLayout.moduleDirectory}/$source"
      done < modules.list
    '')
    (steps.split "mtl-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      paths = [
        "lib"
        "share/mtl-bootstrap"
      ];
    })
  ];
  meta = {
    description = "Complete mtl monad-class source modules for the MicroHs construction profile";
    homepage = "https://hackage.haskell.org/package/mtl";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
