{ tvp, ... }:
let
  pname = "ghc-boot-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-6.2.2.nix;
        opts = {
          referenceRevision = "5ae701d7bc208637aee225dfd11d606718cf218c";
          referenceHash = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
          referenceSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/5ae701d7bc208637aee225dfd11d606718cf218c";
            })
              {
                version = "5ae701d7bc208637aee225dfd11d606718cf218c";
                sha256 = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
              };
        };
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the original package manager and bundled Parsec with the qualified native stage3 GHC6.2.2 compiler, preserving the reference's boot interface for the original build system.";
          } tvp.packages.ghc-self-bootstrap_6_2_2;
          targetBase = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the complete matching native6.2.2 base and its actual C/link package options and interfaces.";
          } tvp.packages.ghc-base-bootstrap_6_2_2;
          haskell98 = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The original ghc-pkg sources import the matching historical Haskell98 modules.";
          } tvp.packages.ghc-haskell98-bootstrap_6_2_2;
          rts = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use measured native GHC6.2.2 target configuration headers and its qualified vanilla unregisterised RTS.";
          } tvp.packages.ghc-rts-bootstrap_6_2_2;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Early GHC Integer garbage collection requires GMP6.1.2's limb ownership rather than the later lazy-zero-limb representation.";
          } tvp.packages.gmp_6_1_2;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Regenerate the authored ParsePkgConfLite grammar with qualified Happy1.19.5 and its source-owned GHC6.2.2 target adaptation.";
          } tvp.packages.happy_1_19_5;
        };
      };
      # Parsec and ghc-pkg are taken from this verified GHC source bundle.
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
        scope = "Stable official GHC source-bundle versions, excluding modern odd-minor development lines and snapshots; each original boot utility/library procedure and target ABI requires qualification.";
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
