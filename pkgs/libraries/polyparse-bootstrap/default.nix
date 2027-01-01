{ tvp, ... }:
tvp.lib.package {
  pname = "polyparse-bootstrap";

  versions = [
    {
      builder = ./build.nix;
      patches = [
        {
          file = ./patches/0001-microhs-monadfail.patch;
          reason = "Retain the MonadFail and source-layout adaptation from the pinned cpphs source-bootstrap reference; all parser variants remain installed.";
        }
        {
          file = ./patches/0002-explicit-composition.patch;
          reason = "Separate the Maybe error formatter's composition operator from indent so MicroHs's always-enabled record-dot syntax preserves the intended function composition.";
        }
      ];
      releases."1.12" = "sha256-9UxjWErOloOB3koGvXMotq3D4adP0zbhhEng3XZQvhU=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version: "https://hackage.haskell.org/package/polyparse-${version}/polyparse-${version}.tar.gz";
    discovery = {
      type = "json-index";
      url = "https://hackage.haskell.org/package/polyparse.json";
      selector = "keys[]";
      include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
    };
  };
  tests = import ./tests/default.nix;
  testDeps.microhs = tvp.lib.packages.withConstraint {
    category = "construction";
    reason = "Qualify this preprocessed source-module profile against the source-built MicroHs 0.17 compatibility API; no GHC/Cabal ABI is claimed.";
  } tvp.packages.microhs-bootstrap_0_17_0_0;
}
