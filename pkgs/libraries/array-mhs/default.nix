{ tvp, ... }:
let
  pname = "array-mhs";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        opts.mutableArrayIdentity = false;
        patches = [
          {
            file = ./patches/0001-unboxed-bool-read.patch;
            reason = "Implement the upstream Bool UArray read stub using the same packed Word index/bit layout as STUArray Bool; preserve immutable Boolean arrays and cross-word boundaries in both releases.";
          }
        ];
        deps.cpphs = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "Preprocess every upstream source module with source-built cpphs 1.20.9 for the qualified MicroHs profile.";
        } tvp.packages.cpphs_1_20_9;
      };
      releases."0.5.8.0" = "sha256-ncmC9EMeoEsaE/l0QtnQovsRP2vtFPG6web24fY+PHA=";
    }
    {
      def = {
        builder = ./build.nix;
        opts.mutableArrayIdentity = true;
        patches = [
          {
            file = ./patches/0001-unboxed-bool-read.patch;
            reason = "Implement the upstream Bool UArray read stub using the same packed Word index/bit layout as STUArray Bool; preserve immutable Boolean arrays and cross-word boundaries in both releases.";
          }
        ];
        deps.cpphs = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "Preprocess every upstream source module with source-built cpphs 1.20.9 for the qualified MicroHs profile.";
        } tvp.packages.cpphs_1_20_9;
      };
      releases."0.5.8.1" = "sha256-PQ8VvuHiXheEcOuHYkMiDUT4PlEVS8YB9Z2gy3At6DE=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url =
        version: "https://hackage.haskell.org/package/array-mhs-${version}/array-mhs-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/array-mhs.json";
        selector = "keys[]";
        include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
      };
    };
    tests = import ./tests/default.nix;
    testDeps.microhs = tvp.lib.packages.withConstraint {
      category = "construction";
      reason = "Qualify the complete upstream MicroHs array port against the source-built MicroHs 0.17 compiler and its Mhs.Array/MutUArr/UArr base interfaces.";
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
