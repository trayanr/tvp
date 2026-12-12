{ tvp, ... }:
let
  pname = "cpphs";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-microhs-source-compat.patch;
            reason = "Retain the pinned cpphs source-bootstrap reference's explicit composition and TimeCompat import changes, with all native and library features enabled.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Construct cpphs from Haskell source with the qualified MicroHs 0.17 compiler and its repaired private UTC time compatibility interface.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          polyparse = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the complete, preprocessed Polyparse 1.12 module profile qualified against this MicroHs construction API before a source GHC provider exists.";
          } tvp.packages.polyparse-bootstrap_1_12;
        };
      };
      releases."1.20.9" = "sha256-l43yrnFD8t35sTVDcDc+0QQ1eEVAG1AAHcocHNMMCx8=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://hackage.haskell.org/package/cpphs-${version}/cpphs-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/cpphs.json";
        selector = "keys[]";
        include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
      };
    };
    tests = import ./tests/default.nix;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
