{
  tvp,
  lib,
  base,
  src,
  version,
  cpphs,
  iso8601TimeSeparator,
  safeHaskellPolicy,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "old-locale-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    cpphs
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/old-locale-bootstrap/src";
    inventory = "share/doc/old-locale-bootstrap/source-inventory.json";
  };
  buildFeatures = {
    profile = "microhs-source-modules";
    moduleCount = 1;
    publicModuleCount = 1;
    publicModule = "System.Locale";
    recordFields = [
      "wDays"
      "months"
      "intervals"
      "amPm"
      "dateTimeFmt"
      "dateFmt"
      "timeFmt"
      "time12Fmt"
    ];
    instances = [
      "Eq"
      "Ord"
      "Show"
    ];
    completeDefaultLocale = true;
    iso8601 = true;
    rfc822 = true;
    inherit iso8601TimeSeparator;
    upstreamSafeHaskellPolicy = safeHaskellPolicy;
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
    (command "old-locale-bootstrap.source-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' '${iso8601TimeSeparator}' '${safeHaskellPolicy}'
      mkdir reconstruction
      cp -r System old-locale.cabal Setup.hs LICENSE reconstruction/
      if test -f changelog.md; then cp changelog.md reconstruction/; fi
    '')
    {
      name = "old-locale-bootstrap.patch";
      enabled = final.patches != [ ];
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "old-locale-bootstrap.preprocess" ''
      # Only a real GHC may select its Safe-Haskell policy. No synthetic GHC
      # version or Cabal MIN_VERSION_base predicate is supplied to MicroHs.
      ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 System/Locale.hs -OLocale.preprocessed
      mv Locale.preprocessed System/Locale.hs
    '')
    (command "old-locale-bootstrap.install" ''
      install -d "$out/${final.sourceLayout.moduleDirectory}/System" "$out/share/doc/old-locale-bootstrap" "$out/share/licenses/old-locale-bootstrap"
      cp System/Locale.hs "$out/${final.sourceLayout.moduleDirectory}/System/"
      cp -r reconstruction "$out/share/doc/old-locale-bootstrap/source"
      cp old-locale.cabal modules.list source-inventory.json "$out/share/doc/old-locale-bootstrap/"
      cp ${./README.md} "$out/share/doc/old-locale-bootstrap/TVP.md"
      cp LICENSE "$out/share/licenses/old-locale-bootstrap/"
      test -s "$out/${final.sourceLayout.moduleDirectory}/System/Locale.hs"
    '')
    (steps.split "old-locale-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths { paths = [ "lib" ]; })
  ];
  meta = {
    description = "Complete old-locale source modules for Haskell compiler construction";
    homepage = "https://hackage.haskell.org/package/old-locale";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
