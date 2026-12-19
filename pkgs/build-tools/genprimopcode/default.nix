{ tvp, ... }:
let
  pname = "genprimopcode";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-6.2.2.nix;
        patches = [
          {
            file = ./patches/0001-modern-parsec-base.patch;
            reason = "Use actual hierarchical base imports and the declared Parsec2 parser API, preserving every historical generator and sanity check without a fabricated GHC version or parser shim.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Compile the complete authored GHC primitive-operation generator with source-built MicroHs0.17 before native GHC is available.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the authored historical module with source-built cpphs1.20.9 and actual compiler selection.";
          } tvp.packages.cpphs_1_20_9;
          parsec = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the complete actual Parsec2.1.0.1 source interfaces matching this GHC6.2.2 generator's original parser primitives and committed-choice behavior.";
          } tvp.packages.parsec-bootstrap_2_1_0_1;
        };
      };
      # This utility has no independent version; use its verified GHC bundle.
      releases."6.2.2" = "a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://downloads.haskell.org/~ghc/${version}/ghc-${version}-src.tar.bz2";
      discovery = {
        type = "directory-index";
        url = "https://downloads.haskell.org/~ghc/";
        pattern = ''href="[0-9]+\.[0-9]+(\.[0-9]+)*/"'';
        normalise =
          raw:
          let
            match = builtins.match ''href="([0-9]+\.[0-9]+(\.[0-9]+)*)/"'' raw;
          in
          if match == null then null else builtins.head match;
        include =
          version:
          builtins.match "[0-9]+\\.[0-9]+(\\.[0-9]{1,7})?" version != null
          && (
            builtins.compareVersions version "5" < 0
            || builtins.match "[0-9]+\\.[0-9]*[02468](\\.[0-9]{1,7})?" version != null
          );
        scope = "Stable GHC source-bundle versions, retaining pre-5 legacy numbering and excluding modern odd-minor development lines, date-stamped snapshots and labelled prereleases; component presence and build layout require qualification for each bundle.";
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
