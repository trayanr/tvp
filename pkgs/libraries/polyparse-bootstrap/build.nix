{
  tvp,
  lib,
  base,
  src,
  version,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "polyparse-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout.moduleDirectory = "lib/polyparse-bootstrap/src";
  buildFeatures = {
    profile = "microhs-source-modules";
    moduleCount = 18;
    byteString = true;
    text = true;
    monadFail = true;
    compatibleBaseAPI = "4.19.1";
  };
  environment = {
    tools = [ tools.python ];
    libraries = [ ];
  };
  runtime.libraries = [ ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    {
      name = "polyparse-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "polyparse-bootstrap.prepare" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} .
    '')
    (command "polyparse-bootstrap.preprocess" ''
      # This is the documented compatibility predicate, not a GHC ABI version.
      minver='-DMIN_VERSION_base(x,y,z)=((x)<4||(x)==4&&(y)<19||(x)==4&&(y)==19&&(z)<=1)'
      while IFS= read -r source; do
        ${tools.gcc}/bin/gcc -E -P -traditional-cpp -undef -x c \
          -D__MHS__=1 '-DVERSION="${final.version}"' "$minver" "$source" -o "$source.preprocessed"
        mv "$source.preprocessed" "$source"
      done < cpp-files.list
    '')
    (command "polyparse-bootstrap.install" ''
      install -d "$out/lib/polyparse-bootstrap" "$out/share/doc/polyparse-bootstrap" "$out/share/licenses/polyparse-bootstrap"
      cp -r src "$out/lib/polyparse-bootstrap/"
      cp polyparse.cabal modules.list "$out/share/doc/polyparse-bootstrap/"
      cp COPYRIGHT LICENCE-LGPL LICENCE-commercial "$out/share/licenses/polyparse-bootstrap/"
      cp ${./patches/LICENSE} "$out/share/licenses/polyparse-bootstrap/reference-BSD3"
      while IFS= read -r module; do
        test -f "$out/${final.sourceLayout.moduleDirectory}/$module"
      done < modules.list
    '')
    (steps.split "polyparse-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths { paths = [ "lib" ]; })
  ];
  meta = {
    description = "Complete Polyparse source modules for the MicroHs compiler bootstrap";
    homepage = "https://hackage.haskell.org/package/polyparse";
    license = lib.licenses.lgpl21Only;
    platforms = [ "x86_64-linux" ];
  };
}
