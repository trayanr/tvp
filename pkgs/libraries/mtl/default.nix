{ tvp, ... }:
let
  pname = "mtl";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-2.2.2.nix;
        base = tvp.bases.gcc_9.full;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build and register native mtl with the source-built GHC8.0.2 ABI, explicitly supported by this release, for Happy1.19.12 and the GHC8.8.4 source route (#504/#501/#491).";
          } tvp.packages.ghc_8_0_2;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Retain the qualified GHC8.0.2 integer-gmp/RTS provider's actual GMP6.3.0 ABI.";
          } tvp.packages.gmp_6_3_0;
        };
      };
      releases."2.2.2" = "8803f48a8ed33296c3a3272f448198737a287ec31baa901af09e2118c829bef6";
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
    tests = import ./tests;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
