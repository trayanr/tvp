{ tvp, ... }:
let
  pname = "happy";
  versionTable = tvp.lib.packages.mkTable [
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
