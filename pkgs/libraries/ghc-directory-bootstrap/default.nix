{ tvp, ... }:
let
  pname = "ghc-directory-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-microhs-6.2.2.patch;
            reason = "Express the qualified GHC6.2.2 Directory port as an explicit source patch, preserving native compiler branches, checked filesystem behavior and the exact former prepared Haskell bytes.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Host the complete authored GHC Directory module with source-built MicroHs0.17 and its actual native makeFFI interface before native GHC is available.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Select the explicit MicroHs source branch without a fabricated GHC identity or a replacement Directory shim.";
          } tvp.packages.cpphs_1_20_9;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the private filesystem ABI module from actual declared C headers and the qualified native compiler.";
          } tvp.packages.hsc2hs_0_65;
          oldTime = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Return genuine classic System.Time.ClockTime values with shared MicroHs class identities, keeping the dependency outside core MicroHs to avoid a compiler cycle.";
          } tvp.packages.old-time-bootstrap_1_1_1_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the complete TimeLocale provider selected by the declared old-time source SDK.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
        };
      };
      # This internal base module is versioned by its verified GHC source bundle.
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
