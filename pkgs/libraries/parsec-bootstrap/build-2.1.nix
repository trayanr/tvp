{
  tvp,
  lib,
  base,
  src,
  version,
  microhs,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "parsec-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    microhs
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/parsec-bootstrap/src";
    dependencyPaths = "share/parsec-bootstrap/source-paths";
  };
  buildFeatures = {
    profile = "microhs-source-modules";
    moduleCount = 10;
    compatibleBaseAPI = "4.19.1";
    generalizedStreams = false;
    legacyCompatibility = true;
    committedChoice = true;
    tokenExpressionPermutation = true;
    parserTransformerIntegrations = false;
    strictLazyTextByteString = false;
    documentationSources = true;
    renderedHaddock = false;
  };
  environment = {
    tools = [ tools.python ];
    libraries = [ ];
  };
  # Retain actual Haskell source-interface providers, not an ELF ABI assertion.
  runtime.libraries = [ final.microhs ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    {
      name = "parsec-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "parsec-bootstrap.module-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . ${final.version} ${./modules-2.1.0.1.json}
      test -f ${final.microhs}/lib/Control/Applicative.hs
    '')
    (command "parsec-bootstrap.reconstruction-source" ''
      mkdir reconstruction
      cp -r Text reconstruction/
      cp parsec.cabal Setup.hs LICENSE reconstruction/
    '')
    (command "parsec-bootstrap.install" ''
      install -d "$out/lib/parsec-bootstrap/src" "$out/share/doc/parsec-bootstrap" "$out/share/licenses/parsec-bootstrap" "$out/share/parsec-bootstrap"
      cp -r Text "$out/lib/parsec-bootstrap/src/"
      cp -r reconstruction "$out/share/doc/parsec-bootstrap/source"
      cp parsec.cabal Setup.hs modules.list "$out/share/doc/parsec-bootstrap/"
      cp ${./README.md} "$out/share/doc/parsec-bootstrap/TVP.md"
      cp LICENSE "$out/share/licenses/parsec-bootstrap/"
      printf '%s\n' '${final.microhs}/lib' > "$out/${final.sourceLayout.dependencyPaths}"
      while IFS= read -r source; do
        test -f "$out/${final.sourceLayout.moduleDirectory}/$source"
      done < modules.list
    '')
    (steps.split "parsec-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      paths = [
        "lib"
        "share/parsec-bootstrap"
      ];
    })
  ];
  meta = {
    description = "Complete legacy Parsec source modules with original committed-choice semantics";
    homepage = "https://hackage.haskell.org/package/parsec";
    license = lib.licenses.bsd2;
    platforms = [ "x86_64-linux" ];
  };
}
