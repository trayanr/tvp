{ tvp, ... }:
let
  pname = "parsec-bootstrap";
  microhs = tvp.lib.packages.withConstraint {
    category = "compatibility";
    reason = "Qualify source modules against source-built MicroHs 0.17 and its actual base/Text/ByteString class identities; native GHC/Cabal registration is separate work.";
  } tvp.packages.microhs-bootstrap_0_17_0_0;
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-2.1.nix;
        deps = { inherit microhs; };
        patches = [
          {
            file = ./patches/0001-modern-classes-2.1.0.1.patch;
            reason = "Supply modern Applicative/Alternative/MonadFail interfaces through the original parser primitives; preserve committed choice, replies and errors.";
          }
        ];
      };
      releases."2.1.0.1" = "sha256-LYXltciysfNBA3zmfh23+kezHAgxNnls/vnluUXGVt8=";
    }
    {
      def = {
        builder = ./build-3.1.nix;
        deps = {
          inherit microhs;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the complete Parsec source interface with declared source-built cpphs1.20.9.";
          } tvp.packages.cpphs_1_20_9;
          mtl = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the actual MicroHs source-module provider within Parsec's mtl >=2.2.2 && <2.4 interface; retain its identical declared transformer class identities.";
          } tvp.packages.mtl-bootstrap;
          transformers = tvp.packages.mtl-bootstrap.tvp.declaredDependencies.transformers;
        };
      };
      releases."3.1.18.0" = "sha256-QC+fEzpxRiZ4+cJXk09QT1XkQdcMVKc+5wWCGCRQ0K8=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://hackage.haskell.org/package/parsec-${version}/parsec-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/parsec.json";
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
