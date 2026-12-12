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
