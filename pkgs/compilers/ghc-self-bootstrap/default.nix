{ pkgs, tvp, ... }:
let
  pname = "ghc-self-bootstrap";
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
            reason = "Rebuild all original GHC6.2.2 compiler modules with the qualified native stage2 compiler before fixed-point qualification and original configure installation.";
          } tvp.packages.ghc-native-bootstrap_6_2_2;
          targetBase = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the complete native target base library and its genuine interfaces from this exact GHC6.2.2 source era.";
          } tvp.packages.ghc-base-bootstrap_6_2_2;
          haskell98 = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The original compiler imports the complete matching Haskell98 compatibility library.";
          } tvp.packages.ghc-haskell98-bootstrap_6_2_2;
          rts = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Link the original compiler against the qualified vanilla unregisterised native RTS and its measured LP64 headers.";
          } tvp.packages.ghc-rts-bootstrap_6_2_2;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Preserve the exact GMP6.1.2 limb ownership expected by early GHC Integer garbage collection.";
          } tvp.packages.gmp_6_1_2;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Regenerate the original three GHC6.2.2 grammars with qualified Happy1.19.5 and its documented target syntax adaptation.";
          } tvp.packages.happy_1_19_5;
          alex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the original GHC Lexer.x with Alex2.1's packed GHC scanner interface and custom input contract.";
          } tvp.packages.alex_2_1_0;
          genprimopcode = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate all ten original primitive metadata includes with this source era's complete generator.";
          } tvp.packages.genprimopcode_6_2_2;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess authored primitive declarations with the declared source-built cpphs tool and measured target headers.";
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
        scope = "Stable official GHC source-bundle versions, excluding modern odd-minor development lines and snapshots; each native self-rebuild procedure and target ABI requires qualification.";
      };
    };
    tests = import ./tests/default.nix;
  };
  canonical = tvp.lib.packages.mkVersions family;
  variants = tvp.lib.packages.mkVariants (
    family
    // {
      inherit pkgs;
      profiles = {
        stage4 = {
          base = family.versionTable."6.2.2".def.base;
          versions."6.2.2" = {
            opts = {
              bootstrapStage = 4;
              documentation = ./README.md;
            };
            deps.ghc = tvp.lib.packages.withConstraint {
              category = "construction";
              reason = "The fourth compiler stage rebuilds the same original GHC6.2.2 sources with the qualified native stage3 compiler.";
            } canonical.ghc-self-bootstrap_6_2_2;
          };
        };
        stage5 = {
          base = family.versionTable."6.2.2".def.base;
          versions."6.2.2" = {
            opts = {
              bootstrapStage = 5;
              documentation = ./README.md;
            };
            deps.ghc = tvp.lib.packages.withConstraint {
              category = "construction";
              reason = "The fifth compiler stage rebuilds all220 original modules with stage4 and supplies the strict all-module emitted-C fixed-point comparison.";
            } variants.stage4.ghc-self-bootstrap_6_2_2;
          };
        };
      };
    }
  );
in
{
  recipes.${pname} = family;
  inherit canonical variants;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
