{ tvp, ... }:
let
  pname = "mtl-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the qualified MicroHs source-module profile with source-built cpphs 1.20.9.";
          } tvp.packages.cpphs_1_20_9;
          transformers = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "This construction profile uses the complete source-owned transformers 0.6.3.0 modules and its qualified MicroHs API, within upstream's >=0.5.6 && <0.7 range.";
          } tvp.packages.transformers-bootstrap_0_6_3_0;
        };
      };
      releases."2.3.2" = "sha256-P5qpT6zTknoqDxiWi/wyALakirURLtDH7DTFN4X9ZLY=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://hackage.haskell.org/package/mtl-${version}/mtl-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/mtl.json";
        selector = "keys[]";
        include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
      };
    };
    tests = import ./tests/default.nix;
    testDeps.microhs = tvp.lib.packages.withConstraint {
      category = "construction";
      reason = "Qualify every mtl module against the source-built MicroHs 0.17 compiler and its compatible base API; GHC/Cabal library registration is separate work.";
    } tvp.packages.microhs-bootstrap_0_17_0_0;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
