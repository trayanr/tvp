{ tvp, ... }:
let
  pname = "old-locale-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        opts = {
          iso8601TimeSeparator = " ";
          safeHaskellPolicy = "none";
        };
        deps.cpphs = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "Preprocess the complete portable locale module with source-built cpphs 1.20.9; no synthetic GHC/Cabal macro identity is supplied.";
        } tvp.packages.cpphs_1_20_9;
      };
      releases = {
        "1.0.0.0" = "sha256-IKS1vD+u4ojklvm2b15KyQwLXTuaVlrNCdECZy2IwJQ=";
        "1.0.0.1" = "sha256-Y6XkZzXl2SnjFI/aosQ/OmpKOx0iqKy/xwD27MbolTE=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        opts = {
          iso8601TimeSeparator = "T";
          safeHaskellPolicy = "none";
        };
        deps.cpphs = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "Preprocess the complete portable locale module with source-built cpphs 1.20.9; no synthetic GHC/Cabal macro identity is supplied.";
        } tvp.packages.cpphs_1_20_9;
      };
      releases = {
        "1.0.0.2" = "sha256-GiWB0U6UQsEgkG7Gwz+WkVG4ieZJb3rOUdRwvjIvSVQ=";
        "1.0.0.3" = "sha256-Xs6SsE7xWUwHzk+wslFJBctwKOnyWRkRJZkmxvW7i/Y=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        opts = {
          iso8601TimeSeparator = "T";
          safeHaskellPolicy = "ghc";
        };
        deps.cpphs = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "Preprocess the complete portable locale module with source-built cpphs 1.20.9; no synthetic GHC/Cabal macro identity is supplied.";
        } tvp.packages.cpphs_1_20_9;
      };
      releases = {
        "1.0.0.4" = "sha256-iE+5tnFdm8VqsegFX+GJf7UoCJht9hvJByyX9plNLZM=";
        "1.0.0.5" = "sha256-pTLs5xdSmBKKTWxS12EojsEaGYnO4198cJoPys/TsBw=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        opts = {
          iso8601TimeSeparator = "T";
          safeHaskellPolicy = "ghc-cabal-base";
        };
        patches = [
          {
            file = ./patches/0001-ghc-safe-policy.patch;
            reason = "Nest the Cabal base predicate inside a real GHC guard, so non-GHC construction never requires a fabricated MIN_VERSION_base or GHC identity; preserve the original Safe policy for genuine GHC builds.";
          }
        ];
        deps.cpphs = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "Preprocess the complete portable locale module with source-built cpphs 1.20.9; no synthetic GHC/Cabal macro identity is supplied.";
        } tvp.packages.cpphs_1_20_9;
      };
      releases = {
        "1.0.0.6" = "sha256-38RSrlnlUiYvNg+fSkhCcBcJaNaCBI4CoHRzvYWvayQ=";
        "1.0.0.7" = "sha256-26+L9riI+5iEVwUHkpaiPD9A7i9EnfcxL39/HeGNe1A=";
      };
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url =
        version: "https://hackage.haskell.org/package/old-locale-${version}/old-locale-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/old-locale.json";
        selector = "keys[]";
        include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
      };
    };
    tests = import ./tests/default.nix;
    testDeps.microhs = tvp.lib.packages.withConstraint {
      category = "construction";
      reason = "Qualify every complete source-module release with source-built MicroHs 0.17 and its actual Prelude API; native GHC/Cabal registration remains a separate profile on #539/#491.";
    } tvp.packages.microhs-bootstrap_0_17_0_0;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
