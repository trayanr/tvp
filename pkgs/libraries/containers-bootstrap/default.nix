{ tvp, ... }:
let
  pname = "containers-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-0.8.nix;
        patches = [
          {
            file = ./patches/0001-data-0.8.patch;
            reason = "Enable portable Data reflection and Seq IsString under explicit __MHS__ guards while retaining GHC-only Generic, Template Haskell and optimizer branches.";
          }
          {
            file = ./patches/0003-checked-int-0.8.patch;
            reason = "Keep trie sign-prefix negation, prefix predecessor and portable bitmap scan sentinels in modular Word arithmetic; preserve extreme signed keys under MicroHs' checked Int arithmetic.";
          }
        ];
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the qualified source profile with source-built cpphs1.20.9.";
          } tvp.packages.cpphs_1_20_9;
          array = tvp.packages.array-mhs;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the source-built MicroHs0.17 base-interface provider for its actual MachDeps.h, shared NFData/NFData1/NFData2 classes and compiler; do not introduce a second incompatible stock deepseq class.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
        };
      };
      releases."0.8" = "sha256-scESf/V7b4RNCzDOpUpiwByhRqSe1JU0hb4a84mpS9g=";
    }
    {
      def = {
        builder = ./build-0.8.1.nix;
        patches = [
          {
            file = ./patches/0002-data-0.8.1.patch;
            reason = "Enable portable Data reflection and Seq IsString under explicit __MHS__ guards while retaining GHC-only Generic, Template Haskell and optimizer branches.";
          }
          {
            file = ./patches/0004-checked-int-0.8.1.patch;
            reason = "Keep trie sign-prefix negation and portable bitmap scan sentinels in modular Word arithmetic; preserve extreme signed keys under MicroHs' checked Int arithmetic.";
          }
        ];
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the qualified source profile with source-built cpphs1.20.9.";
          } tvp.packages.cpphs_1_20_9;
          array = tvp.packages.array-mhs;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the source-built MicroHs0.17 base-interface provider for its actual MachDeps.h, shared NFData/NFData1/NFData2 classes and compiler; do not introduce a second incompatible stock deepseq class.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
        };
      };
      releases."0.8.1" = "sha256-m9D1FWMGsEp5nDL/SaYSn3yN1uyWxt3reIWXX//8npk=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url =
        version: "https://hackage.haskell.org/package/containers-${version}/containers-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/containers.json";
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
