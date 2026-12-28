{ tvp, ... }:
let
  microhs = tvp.lib.packages.withConstraint {
    category = "compatibility";
    reason = "Qualify source modules against source-built MicroHs 0.17 and its actual base class identities; native GHC/Cabal registration is separate work.";
  } tvp.packages.microhs-bootstrap_0_17_0_0;
in
tvp.lib.package {
  pname = "parsec-bootstrap";

  versions = [
    {
      builder = ./build-2.1.nix;
      deps = { inherit microhs; };
      patches = [
        {
          file = ./patches/0001-modern-classes-2.1.0.1.patch;
          reason = "Supply modern Applicative/Alternative/MonadFail interfaces through the original parser primitives; preserve committed choice, replies and errors.";
        }
      ];
      releases."2.1.0.1" = "sha256-LYXltciysfNBA3zmfh23+kezHAgxNnls/vnluUXGVt8=";
    }
  ];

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
}
