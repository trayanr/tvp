{ tvp, ... }:
let
  pname = "quickcheck";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-2.6.nix;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Construct QuickCheck2.6 and its registered libraries with the source-built GHC7.4.2/Cabal1.14 ABI qualified by CI495, for the authored Alex3.1.3 scanner route to GHC7.8.4.";
          } tvp.packages.ghc_7_4_2;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the GMP6.1.2 integer-gmp/RTS ABI of this native GHC7.4.2 construction and consumer profile.";
          } tvp.packages.gmp_6_1_2;
        };
      };
      releases."2.6" = "8001c00a1892714d914e5007ba72cdd428c1ea4c6b8418c6cb5e7809753d970d";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://hackage-content.haskell.org/package/QuickCheck-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/QuickCheck.json";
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
