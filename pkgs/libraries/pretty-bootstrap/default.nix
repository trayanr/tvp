{ tvp, ... }:
let
  pname = "pretty-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-microhs-base-interfaces.patch;
            reason = "Select the existing compatible Semigroup/Monoid and Prelude interfaces under explicit __MHS__ guards, retain portable Show/Eq, and leave unsupported GHC Generic deriving in its original compiler branch.";
          }
        ];
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the qualified source profile with source-built cpphs 1.20.9.";
          } tvp.packages.cpphs_1_20_9;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the source-built MicroHs 0.17 base-interface provider, including its shared NFData class, and the same compiler for installed qualification.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
        };
      };
      releases."1.1.3.6" = "sha256-6xLMI8uvfT8+Kl6ATi4N2yotmNOtRWYX0bh/05UdZug=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://hackage.haskell.org/package/pretty-${version}/pretty-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/pretty.json";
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
