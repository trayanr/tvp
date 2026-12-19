{ tvp, ... }:
let
  pname = "ghc-base-bootstrap";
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
            reason = "Build all target base modules through the source-built GHC6.2.2 hosted compiler, before a native GHC compiler exists.";
          } tvp.packages.ghc-bootstrap_6_2_2;
          rts = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the exact source-built GHC6.2.2 vanilla unregisterised RTS and its qualified LP64 headers for the target base ABI.";
          } tvp.packages.ghc-rts-bootstrap_6_2_2;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the RTS's GMP6.1.2 limb ownership and headers; later lazy-zero GMP allocation is incompatible with GHC6.2.2's collected Integer representation.";
          } tvp.packages.gmp_6_1_2;
          genprimopcode = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the original GHC6.2.2 primitive wrappers from this bundle's primops declarations with its source-built generator.";
          } tvp.packages.genprimopcode_6_2_2;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate all four target base HSC modules with the complete original GHC6.2.2 hsc2hs0.65, explicit target compiler and qualified RTS headers.";
          } tvp.packages.hsc2hs_0_65;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess authored primitive declarations with the declared source-built cpphs1.20.9 before genprimopcode.";
          } tvp.packages.cpphs_1_20_9;
        };
      };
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
        scope = "Stable official GHC source-bundle versions, excluding modern odd-minor development lines and snapshots; each target base layout and compiler/runtime ABI requires separate qualification.";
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
