{ tvp, ... }:
let
  pname = "alex";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-2.1.0.nix;
        patches = [
          {
            file = ./patches/0001-microhs-2.1.0.patch;
            reason = "Use actual modern class/exception/array/map interfaces on MicroHs and preserve composition, all wrappers and portable/GHC targets without fabricating a GHC version or replacing provider semantics.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Qualify the authored Alex scanner route with source-built MicroHs 0.17 and its actual base/FFI interfaces before native GHC is available.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the declared source-built cpphs1.20.9 for complete compiler-stage preprocessing with the actual MicroHs macro.";
          } tvp.packages.cpphs_1_20_9;
          happy = tvp.packages.happy;
          array = tvp.packages.array-mhs;
          containers = tvp.packages.containers-bootstrap;
        };
        opts = {
          ghcLexerSource = import <nix/fetchurl.nix> {
            name = "ghc-6.2.2-lexer-source.tar.bz2";
            url = "https://downloads.haskell.org/~ghc/6.2.2/ghc-6.2.2-src.tar.bz2";
            sha256 = "a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852";
          };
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
      };
      releases."2.1.0" = "0b9c1246ca6ef27df4bfcb16d13cf7525d943ba2edc897d628605e1c9bd7d58b";
    }
    {
      def = {
        builder = ./build-2.3.2.nix;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the exact Alex2.3.2 template/scanner era shipped by GHC6.12.3 with the source-built registered GHC6.10.4 qualified by CI461.";
          } tvp.packages.ghc_6_10_4;
          bootstrapAlex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the authored Scan.x with the qualified Alex2.1 authored-scanner route before native self-regeneration; no archived scanner is compiled.";
          } tvp.packages.alex_2_1_0;
          happy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the authored Parser.y with the qualified native Happy1.18.4 rather than compiling the archive's Happy1.17 output.";
          } tvp.packages.happy_1_18_4;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the native GHC6.10.4 Integer/RTS ABI used to construct this generator.";
          } tvp.packages.gmp_6_1_2;
        };
        opts.ghcLexerSource = import <nix/fetchurl.nix> {
          name = "ghc-6.12.3-lexer-source.tar.bz2";
          url = "https://downloads.haskell.org/~ghc/6.12.3/ghc-6.12.3-src.tar.bz2";
          sha256 = "6cbdbe415011f2c7d15e4d850758d8d393f70617b88cb3237d2c602bb60e5e68";
        };
      };
      releases."2.3.2" = "6715a4c27b15a74d8f31cbb6a7d654b9cb6766d74980c75b65dee7c627049f43";
    }
    {
      def = {
        builder = ./build-2.3.5.nix;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the exact Alex2.3.5 template/scanner era shipped by GHC7.4.2 with source-built GHC6.12.3, qualified by signed CI474.";
          } tvp.packages.ghc_6_12_3;
          bootstrapAlex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the authored Alex2.3.5 scanner with the qualified native Alex2.3.2 before native self-regeneration; archived generated code is comparison data only.";
          } tvp.packages.alex_2_3_2;
          happy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the authored Alex2.3.5 Parser.y with the source-built Happy1.18.6 generator being qualified for the same GHC7.4.2 source era.";
          } tvp.packages.happy_1_18_6;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the declared GMP6.1.2 Integer/RTS provider of the source-built GHC6.12.3 construction compiler.";
          } tvp.packages.gmp_6_1_2;
        };
        opts.ghcLexerSource =
          (tvp.lib.sources.archive {
            url = "https://downloads.haskell.org/~ghc/7.4.2/ghc-7.4.2-src.tar.bz2";
          })
            {
              version = "7.4.2";
              sha256 = "f2ee1289a33cc70539287129841acc7eaf16112bb60c59b5a6ee91887bfd836d";
            };
      };
      releases."2.3.5" = "2ea6d30b98881c0fd57bfafae024050cd98dc5b0140d64a6d722c64a098ed253";
    }
    {
      def = {
        builder = ./build-3.1.3.nix;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the verified GHC7.8.4 scanner-template era with the source-built GHC7.4.2 qualified in signed CI495.";
          } tvp.packages.ghc_7_4_2;
          bootstrapAlex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the authored Scan.x with qualified native Alex2.3.5 before two fresh native generations; all archived generated scanners remain comparison data only.";
          } tvp.packages.alex_2_3_5;
          happy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the authored Parser.y using the qualified source-built Happy1.19.5 bootstrap route without introducing a generator/compiler cycle.";
          } tvp.packages.happy_1_19_5;
          quickcheck = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Alex3.1.3 Data.Ranged modules import real QuickCheck Arbitrary/CoArbitrary and property interfaces; preserve those native GHC7.4.2 interfaces.";
          } tvp.packages.quickcheck_2_6;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the GMP6.1.2 Integer/RTS provider of the source-built GHC7.4.2 construction compiler.";
          } tvp.packages.gmp_6_1_2;
        };
        opts.ghcLexerSource =
          (tvp.lib.sources.archive {
            url = "https://downloads.haskell.org/~ghc/7.8.4/ghc-7.8.4-src.tar.xz";
          })
            {
              version = "7.8.4";
              sha256 = "c319cd94adb284177ed0e6d21546ed0b900ad84b86b87c06a99eac35152982c4";
            };
      };
      releases."3.1.3" = "8d41a6e72a016155f00c846f7146ab4b27fe9640668a4b592d6a9b856f970a92";
    }
    {
      def = {
        builder = ./build-3.2.5.nix;
        base = tvp.bases.gcc_9.full;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the exact Alex3.2.5 emitted-header/template era in all four GHC8.8.4 scanners with the complete source-built GHC8.0.2 qualified by signed CI532.";
          } tvp.packages.ghc_8_0_2;
          bootstrapAlex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the authored Scan.x.boot with qualified native Alex3.1.3 before two fresh native generations; all archived generated scanners remain comparison data only.";
          } tvp.packages.alex_3_1_3;
          happy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate Parser.y.boot with the complete source-built Happy1.19.12 qualified by signed CI536; do not compile the archived generated parser.";
          } tvp.packages.happy_1_19_12;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Reconstruct all fifteen templates from owned raw sources with cpphs1.20.9, matching original gen-alex-sdist macro/line-pragma semantics.";
          } tvp.packages.cpphs_1_20_9;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the native GHC8.0.2 integer-gmp/RTS provider's actual GMP6.3.0 ABI.";
          } tvp.packages.gmp_6_3_0;
        };
        opts.ghcLexerSource =
          (tvp.lib.sources.archive {
            url = "https://downloads.haskell.org/~ghc/8.8.4/ghc-8.8.4-src.tar.xz";
          })
            {
              version = "8.8.4";
              sha256 = "f0505e38b2235ff9f1090b51f44d6c8efd371068e5a6bb42a2a6d8b67b5ffc2d";
            };
      };
      releases."3.2.5" = "b77c8a1270767c64e2adb21a6e91ee7cd904ba17edae17bc20fd03da5256e0e3";
    }
    {
      def = {
        builder = ./build-3.2.7.4.nix;
        base = tvp.bases.gcc_9.full;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The release's tested-with list includes GHC 9.0.2. Use the qualified source-built compiler from CI568 to construct the generator and test the consumer requiring it.";
          } tvp.packages.ghc_9_0_2;
          bootstrapAlex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The authored scanner grammar fits the signed Alex 3.2.5 seed. Two new 3.2.7.4 generations verify the fixed point.";
          } tvp.packages.alex_3_2_5;
          happy = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the authored boot parser with the qualified Happy 1.19.12 seed. Its grammar only uses the supported token, monad and lexer declarations.";
          } tvp.packages.happy_1_19_12;
          gmp = tvp.packages.gmp_6;
          ffi = tvp.packages.ghc_9_0_2.tvp.declaredDependencies.ffi;
          numactl = tvp.packages.ghc_9_0_2.tvp.declaredDependencies.numactl;
        };
        opts = {
          taggedSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/haskell/alex/tar.gz/0f164859aafd4103844f9718df5837eb2ae993b2";
            })
              {
                version = "0f164859aafd4103844f9718df5837eb2ae993b2";
                sha256 = "80585f837cd6fe6cd27231880958c7620fa2e6e45c6627dfe6a813b8c9045080";
              };
          ghcLexerSource =
            (tvp.lib.sources.archive {
              url = "https://downloads.haskell.org/~ghc/9.4.8/ghc-9.4.8-src.tar.xz";
            })
              {
                version = "9.4.8";
                sha256 = "0bf407eb67fe3e3c24b0f4c8dea8cb63e07f63ca0f76cf2058565143507ab85e";
              };
        };
      };
      releases."3.2.7.4" = "8a13fa01ea00883aa3d75d15ce848835b18631b8c9a4966961492d7c6095226f";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://hackage.haskell.org/package/alex-${version}/alex-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/alex.json";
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
