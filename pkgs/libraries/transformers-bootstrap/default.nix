{ tvp, ... }:
let
  pname = "transformers-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-microhs-constant-data.patch;
            reason = "Qualify Constant's supported Data reflection on MicroHs without enabling its upstream compiler's unimplemented Generic conversion stubs.";
          }
        ];
        deps.cpphs = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "Prepare this fixed MicroHs/base-API source profile with the qualified source-built Haskell-aware cpphs 1.20.9 provider.";
        } tvp.packages.cpphs_1_20_9;
      };
      releases."0.6.3.0" = "sha256-UWjejy8Hkylo64NJ2hCTs8Hx5j+3pUR7SBYY6nM/9oM=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url =
        version:
        "https://hackage.haskell.org/package/transformers-${version}/transformers-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/transformers.json";
        selector = "keys[]";
        include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
      };
    };
    tests = import ./tests/default.nix;
    testDeps.microhs = tvp.lib.packages.withConstraint {
      category = "construction";
      reason = "Qualify every active transformer module against source-built MicroHs 0.17 and the documented compatible base 4.19.1 API; no GHC/Cabal ABI is claimed.";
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
