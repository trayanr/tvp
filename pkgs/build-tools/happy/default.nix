{ tvp, ... }:
let
  pname = "happy";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-1.16.nix;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the GHC6.6-era Happy generator with the qualified original installed GHC6.2.2, including its complete native and legacy library interfaces.";
          } tvp.packages.ghc-installed-bootstrap_6_2_2;
          bootstrapHappy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate both authored Happy1.16 grammars with the qualified source-built Happy1.19.5 before native self-regeneration; no shipped parser seed is compiled.";
          } tvp.packages.happy_1_19_5;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the native GHC6.2.2 Integer/RTS ABI used by this historical generator.";
          } tvp.packages.gmp_6_1_2;
        };
        opts = {
          referenceRevision = "5ae701d7bc208637aee225dfd11d606718cf218c";
          referenceSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/5ae701d7bc208637aee225dfd11d606718cf218c";
            })
              {
                version = "5ae701d7bc208637aee225dfd11d606718cf218c";
                sha256 = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
              };
          compatibilitySource =
            (tvp.lib.sources.archive {
              url = "https://downloads.haskell.org/~ghc/6.6/ghc-6.6-src.tar.bz2";
            })
              {
                version = "6.6";
                sha256 = "79b2a29136d56c8120a526188297603304dc80d3093cda76fde939df7d4dcc7e";
              };
        };
      };
      releases."1.16" = "4da47f4904dbdddfb58140edb0395383feba72dfc77759e57587a526dd9496c5";
    }
    {
      def = {
        builder = ./build-1.18.4.nix;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the generator named by GHC6.10.4's shipped parser headers with the source-built registered GHC6.6 qualified by CI453.";
          } tvp.packages.ghc_6_6;
          bootstrapHappy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate both authored Happy1.18.4 grammars with the source-built Happy1.19.5 before native self-regeneration; archived generated parsers are comparison data only.";
          } tvp.packages.happy_1_19_5;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the declared GMP6.1.2 Integer/RTS provider of the native GHC6.6 construction compiler.";
          } tvp.packages.gmp_6_1_2;
        };
      };
      releases."1.18.4" = "909bec4541a92d3765e74756f752514d2d03ec7a5d3e74c18268a57fe7ffa832";
    }
    {
      def = {
        builder = ./build-1.18.6.nix;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the exact Happy1.18.6 generator named by all six GHC7.4.2 shipped parsers with source-built GHC6.12.3, qualified by signed CI474.";
          } tvp.packages.ghc_6_12_3;
          bootstrapHappy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate both authored Happy1.18.6 grammars with the qualified source-built Happy1.19.5 route used by the earlier native generators before two native self-generations; archived parsers are comparison data only.";
          } tvp.packages.happy_1_19_5;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the declared GMP6.1.2 Integer/RTS provider of the source-built GHC6.12.3 construction compiler.";
          } tvp.packages.gmp_6_1_2;
        };
        opts.ghcParserSource =
          (tvp.lib.sources.archive {
            url = "https://downloads.haskell.org/~ghc/7.4.2/ghc-7.4.2-src.tar.bz2";
          })
            {
              version = "7.4.2";
              sha256 = "f2ee1289a33cc70539287129841acc7eaf16112bb60c59b5a6ee91887bfd836d";
            };
      };
      releases."1.18.6" = "840c8fb6b9795faa4fae3c3bf3fb28ad403bc6891002dc703007870823b7cd60";
    }
    {
      def = {
        builder = ./build-1.19.4.nix;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the exact Happy1.19.4 generator named by all five GHC7.8.4 shipped parsers with the complete source-built GHC7.4.2 qualified by signed CI495.";
          } tvp.packages.ghc_7_4_2;
          bootstrapHappy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate both authored Happy1.19.4 grammars with the existing source-built MicroHs Happy1.19.5 before two native generations; retain the earlier canonical bootstrap route without a dependency cycle.";
          } tvp.packages.happy_1_19_5;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the declared GMP6.1.2 Integer/RTS provider of the source-built GHC7.4.2 construction compiler.";
          } tvp.packages.gmp_6_1_2;
        };
        opts.ghcParserSource =
          (tvp.lib.sources.archive {
            url = "https://downloads.haskell.org/~ghc/7.8.4/ghc-7.8.4-src.tar.xz";
          })
            {
              version = "7.8.4";
              sha256 = "c319cd94adb284177ed0e6d21546ed0b900ad84b86b87c06a99eac35152982c4";
            };
      };
      releases."1.19.4" = "6be499f66c61f8c48cbbbcb70515eb8e62c2bfa08adcc8c9474e7ae343a6936d";
    }
    {
      def = {
        builder = ./build-1.19.5.nix;
        patches = [
          {
            file = ./patches/0001-modern-except-1.19.5.patch;
            reason = "Use the equivalent upstream 1.21 ExceptT interface with the real modern mtl provider; retain parameter-rule errors and transformer behavior.";
          }
          {
            file = ./patches/0002-glr-modern-base-1.19.5.patch;
            reason = "Backport upstream 1.21's real Applicative, System.IO and Text.PrettyPrint GLR runtime interfaces; retain portable debug traces and forest behavior.";
          }
          {
            file = ./patches/0003-debug-interfaces-1.19.5.patch;
            reason = "Enable upstream developer diagnostics with the two upstream 1.21 LR-item Show instances and remove its unused obsolete System.IOExts import.";
          }
          {
            file = ./patches/0004-microhs-composition-1.19.5.patch;
            reason = "Separate actual function-composition operators from lowercase names so MicroHs' always-enabled record-dot parser does not regroup GLR header rendering or lexer predicates; preserve every backend and its semantics.";
          }
          {
            file = ./patches/0006-explicit-parse-failure-1.19.5.patch;
            reason = "Return parser and lexer failures explicitly through ReaderT/Left, as in the modern upstream failure mechanism, instead of requiring a removed Either String MonadFail instance; preserve all three original messages and authored grammar regeneration.";
          }
          {
            file = ./patches/0007-explicit-monad-import-1.19.5.patch;
            reason = "Import when directly from Control.Monad, matching modern upstream Grammar, instead of relying on the historical Control.Monad.Writer re-export removed by modern mtl; preserve attribute arity validation.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the qualified source-built MicroHs 0.17 construction compiler and its shared base interfaces, before a native GHC provider exists.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built cpphs 1.20.9 for reviewed compiler stages and all old template modes.";
          } tvp.packages.cpphs_1_20_9;
          array = tvp.packages.array-mhs;
          containers = tvp.packages.containers-bootstrap;
          mtl = tvp.packages.mtl-bootstrap;
          transformers = tvp.packages.mtl-bootstrap.tvp.declaredDependencies.transformers;
          pretty = tvp.packages.pretty-bootstrap;
          bootstrapHappy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate both historical parser inputs with the real source-built Happy 1.21 authored-Oracle route; do not admit a generated parser seed from an external compiler.";
          } tvp.packages.happy_1_21_0;
        };
      };
      releases."1.19.5" = "sha256-YvA6wR17S5kT8hL1qi7uEIfztG3AfXmdQeGFT/AoQ9o=";
    }
    {
      def = {
        builder = ./build-1.19.12.nix;
        base = tvp.bases.gcc_9.full;
        # Hackage omits this release's authored grammars and raw templates.
        # The exact official tag owns all124 unchanged common release files.
        source = tvp.lib.sources.archive {
          url = "https://codeload.github.com/haskell/happy/tar.gz/3ea1aa76d9a2e87f23fde830b1e42d62e20c3f4c";
          discovery = {
            type = "json-index";
            url = "https://hackage.haskell.org/package/happy.json";
            selector = "keys[]";
            include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
          };
        };
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the exact Happy1.19.12 generator named by GHC8.8.4 with the source-built GHC8.0.2 ABI, qualified across16 profiles by signed CI532.";
          } tvp.packages.ghc_8_0_2;
          mtl = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the complete native mtl2.2.2 private GHC8.0.2 package database, qualified by CI533, within this release's >=2.2.1 bound; the MicroHs source-module provider has a different interface.";
          } tvp.packages.mtl_2_2_2;
          bootstrapHappy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate both authored1.19.12 grammars with the existing source-built MicroHs Happy1.19.5 before two native generations; keep this earlier canonical bootstrap route independent.";
          } tvp.packages.happy_1_19_5;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate all supported templates with source-built cpphs1.20.9 using the exact1.19.12 gen-happy-sdist line-pragma/macro semantics.";
          } tvp.packages.cpphs_1_20_9;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the GHC8.0.2 integer-gmp/RTS provider's actual GMP6.3.0 ABI.";
          } tvp.packages.gmp_6_3_0;
        };
        opts = {
          upstreamRevision = "3ea1aa76d9a2e87f23fde830b1e42d62e20c3f4c";
          releaseComparisonSource =
            (tvp.lib.sources.archive {
              url = "https://hackage.haskell.org/package/happy-1.19.12/happy-1.19.12.tar.gz";
            })
              {
                version = "1.19.12";
                sha256 = "fb9a23e41401711a3b288f93cf0a66db9f97da1ce32ec4fffea4b78a0daeb40f";
              };
          ghcParserSource =
            (tvp.lib.sources.archive {
              url = "https://downloads.haskell.org/~ghc/8.8.4/ghc-8.8.4-src.tar.xz";
            })
              {
                version = "8.8.4";
                sha256 = "f0505e38b2235ff9f1090b51f44d6c8efd371068e5a6bb42a2a6d8b67b5ffc2d";
              };
        };
      };
      releases."1.19.12" = "493472915b50ee2b41d6c4f110498931faba22dfca71b2e385c43bae8a92c20d";
    }
    {
      def = {
        builder = ./build-1.20.1.1.nix;
        base = tvp.bases.gcc_9.full;
        # The Hackage archive ships generated parsers and templates. This
        # release tag also contains the authored grammars and source templates.
        source = tvp.lib.sources.archive {
          url = "https://codeload.github.com/haskell/happy/tar.gz/b7aea886857e812ec17b2c007ca74994a31b78fb";
          discovery = {
            type = "json-index";
            url = "https://hackage.haskell.org/package/happy.json";
            selector = "keys[]";
            include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
          };
        };
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The Happy release lists GHC 9.0.2 as tested. Use that qualified source-built compiler and its bundled mtl to prepare GHC 9.4 and later.";
          } tvp.packages.ghc_9_0_2;
          bootstrapHappy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built Happy 1.19.12 to generate the authored grammars before native self-regeneration.";
          } tvp.packages.happy_1_19_12;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Reuse the qualified cpphs 1.20.9 template procedure for the unchanged gen-happy-sdist preprocessor options.";
          } tvp.packages.cpphs_1_20_9;
          gmp = tvp.packages.ghc_9_0_2.tvp.declaredDependencies.gmp;
          ffi = tvp.packages.ghc_9_0_2.tvp.declaredDependencies.ffi;
          numactl = tvp.packages.ghc_9_0_2.tvp.declaredDependencies.numactl;
        };
        opts.releaseComparisonSource =
          (tvp.lib.sources.archive {
            url = "https://hackage.haskell.org/package/happy-1.20.1.1/happy-1.20.1.1.tar.gz";
          })
            {
              version = "1.20.1.1";
              sha256 = "8b4e7dc5a6c5fd666f8f7163232931ab28746d0d17da8fa1cbd68be9e878881b";
            };
      };
      releases."1.20.1.1" = "8360a1b96932a73530c5225615ec7029d2ae28f0c6b975951a4132817e3ca3bd";
    }
    {
      def = {
        builder = ./build-1.21.0.nix;
        patches = [
          {
            file = ./patches/0005-microhs-composition-1.21.0.patch;
            reason = "Separate actual function-composition operators from lowercase names so MicroHs' always-enabled record-dot parser does not regroup GLR header rendering or lexer predicates; preserve the real Oracle/full GLR backend.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the qualified source-built MicroHs 0.17 construction compiler and its shared base interfaces, before a native GHC provider exists.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built cpphs 1.20.9 to preprocess the authored Oracle and complete compiler stages.";
          } tvp.packages.cpphs_1_20_9;
          array = tvp.packages.array-mhs;
          containers = tvp.packages.containers-bootstrap;
          mtl = tvp.packages.mtl-bootstrap;
          transformers = tvp.packages.mtl-bootstrap.tvp.declaredDependencies.transformers;
          pretty = tvp.packages.pretty-bootstrap;
        };
      };
      releases."1.21.0" = "sha256-x7DYDEdXmL4Pc1sPl9d4Ob5f0EIpRFWwEAswezicoGc=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://hackage.haskell.org/package/happy-${version}/happy-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/happy.json";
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
