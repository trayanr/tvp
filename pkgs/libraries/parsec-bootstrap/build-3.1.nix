{
  tvp,
  lib,
  base,
  src,
  version,
  microhs,
  cpphs,
  mtl,
  transformers,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  mtlModules = "${final.mtl}/${final.mtl.specification.sourceLayout.moduleDirectory}";
  transformerModules = "${final.transformers}/${final.transformers.specification.sourceLayout.moduleDirectory}";
in
{
  pname = "parsec-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    microhs
    cpphs
    mtl
    transformers
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/parsec-bootstrap/src";
    dependencyPaths = "share/parsec-bootstrap/source-paths";
  };
  buildFeatures = {
    profile = "microhs-source-modules";
    moduleCount = 25;
    compatibleBaseAPI = "4.19.1";
    generalizedStreams = true;
    legacyCompatibility = true;
    committedChoice = true;
    tokenExpressionPermutation = true;
    parserTransformerIntegrations = true;
    strictLazyTextByteString = true;
    documentationSources = true;
    renderedHaddock = false;
  };
  environment = {
    tools = [
      tools.python
      final.cpphs
    ];
    libraries = [ ];
  };
  # Retain actual Haskell source-interface providers, not an ELF ABI assertion.
  runtime.libraries = [
    final.microhs
    final.mtl
    final.transformers
  ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "parsec-bootstrap.module-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . ${final.version} ${./modules-3.1.18.0.json}
      test -f ${final.microhs}/lib/Control/Applicative.hs
      test -f ${final.microhs}/lib/Data/ByteString/Char8.hs
      test -f ${final.microhs}/lib/Data/Text/Lazy/IO.hs
      test -f ${mtlModules}/Control/Monad/Reader/Class.hs
      test -f ${transformerModules}/Control/Monad/Trans/Class.hs
    '')
    (command "parsec-bootstrap.reconstruction-source" ''
      mkdir reconstruction
      cp -r src test reconstruction/
      cp parsec.cabal Setup.hs LICENSE README.md ChangeLog.md reconstruction/
    '')
    (command "parsec-bootstrap.preprocess" ''
      minver='-DMIN_VERSION_base(x,y,z)=((x)<4||(x)==4&&(y)<19||(x)==4&&(y)==19&&(z)<=1)'
      while IFS= read -r source; do
        ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 "$minver" "$source" -O"$source.preprocessed"
        mv "$source.preprocessed" "$source"
      done < modules.list
    '')
    (command "parsec-bootstrap.install" ''
      install -d "$out/lib/parsec-bootstrap/src" "$out/share/doc/parsec-bootstrap" "$out/share/licenses/parsec-bootstrap" "$out/share/parsec-bootstrap"
      cp -r src/Text "$out/lib/parsec-bootstrap/src/"
      cp -r reconstruction "$out/share/doc/parsec-bootstrap/source"
      cp parsec.cabal Setup.hs modules.list "$out/share/doc/parsec-bootstrap/"
      cp ${./README.md} "$out/share/doc/parsec-bootstrap/TVP.md"
      cp LICENSE "$out/share/licenses/parsec-bootstrap/"
      printf '%s\n' '${mtlModules}' '${transformerModules}' '${final.microhs}/lib' > "$out/${final.sourceLayout.dependencyPaths}"
      while IFS= read -r source; do
        test -f "$out/${final.sourceLayout.moduleDirectory}/''${source#src/}"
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
    description = "Complete generalized Parsec and legacy compatibility source modules";
    homepage = "https://hackage.haskell.org/package/parsec";
    license = lib.licenses.bsd2;
    platforms = [ "x86_64-linux" ];
  };
}
