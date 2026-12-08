{
  tvp,
  lib,
  base,
  src,
  version,
  cpphs,
  patches ? [ ],
  mutableArrayIdentity ? false,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "array-mhs";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    cpphs
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout.moduleDirectory = "lib/array-mhs/src";
  buildFeatures = {
    profile = "microhs-source-modules";
    moduleCount = 17;
    publicModuleCount = 15;
    boxedImmutable = true;
    mutableIOAndST = true;
    unboxed = true;
    storable = true;
    safeAndUnsafeFacades = true;
    booleanUnboxedRead = true;
    inherit mutableArrayIdentity;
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
    (command "array-mhs.module-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}'
    '')
    (command "array-mhs.reconstruction-source" ''
      mkdir reconstruction
      cp -r Data reconstruction/
      cp array-mhs.cabal LICENSE reconstruction/
    '')
    {
      name = "array-mhs.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "array-mhs.preprocess" ''
      while IFS= read -r source; do
        ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 "$source" -O"$source.preprocessed"
        mv "$source.preprocessed" "$source"
      done < modules.list
    '')
    (command "array-mhs.install" ''
      install -d "$out/${final.sourceLayout.moduleDirectory}" "$out/share/doc/array-mhs" "$out/share/licenses/array-mhs"
      cp -r Data "$out/${final.sourceLayout.moduleDirectory}/"
      cp -r reconstruction "$out/share/doc/array-mhs/source"
      cp array-mhs.cabal modules.list "$out/share/doc/array-mhs/"
      cp ${./README.md} "$out/share/doc/array-mhs/TVP.md"
      cp LICENSE "$out/share/licenses/array-mhs/"
      while IFS= read -r source; do
        test -f "$out/${final.sourceLayout.moduleDirectory}/$source"
      done < modules.list
    '')
    (steps.split "array-mhs.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      paths = [
        "lib"
        "share/doc/array-mhs"
      ];
    })
  ];
  meta = {
    description = "Complete upstream array-mhs source modules for MicroHs";
    homepage = "https://hackage.haskell.org/package/array-mhs";
    license = [
      lib.licenses.asl20
      lib.licenses.bsd3
    ];
    platforms = [ "x86_64-linux" ];
  };
}
