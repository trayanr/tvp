{ tvp, ... }:
tvp.lib.package {
  pname = "attr";

  versions = [
    {
      builder = ./build.nix;
      opts.installedInterface.libraryFile = "libattr.so.1.1.250";
      opts.upstreamProfile = "test";
      releases."2.5.0" = "sha256-QhUBw/elarEuLDShh7yuRPfRQfllreGNAeYmHROPFjs=";
    }
    {
      builder = ./build.nix;
      opts.installedInterface.libraryFile = "libattr.so.1.1.2501";
      opts.upstreamProfile = "test";
      releases."2.5.1" = "sha256-uuHGlJslig1oABNnzgx0HOvazdO2KWXRfl6yPNeK2vg=";
    }
    {
      builder = ./build.nix;
      opts.installedInterface.libraryFile = "libattr.so.1.1.2502";
      opts.upstreamProfile = "test";
      releases."2.5.2" = "sha256-Ob9nRS+kHQlIwhl2AQU/SLPXigKTiXNDMqYwmmgMbIc=";
    }
    {
      builder = ./build.nix;
      opts.installedInterface.libraryFile = "libattr.so.1.1.2600";
      releases."2.6.0" = "sha256-1C+jdFExgLtIyxGkZpb0iCQOUST/HmrYiwq/9waYVhI=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://download.savannah.nongnu.org/releases/attr/";
    archive = "attr-{version}.tar.gz";
    discovery = {

      # Extract the complete filename first: a family-specific substring would
      # turn prefixattr-2.6.0.tar.gz into a false attr release.
      pattern = ''[^"<>/[:space:]]+\.tar\.[^"<>/[:space:]]+'';
      normalise =
        file:
        let
          match = builtins.match "attr-([0-9]+\\.[0-9]+\\.[0-9]+)(\\.src)?\\.tar\\.gz" file;
        in
        if match == null then null else builtins.head match;
    };
  };
  tests = import ./tests/installed.nix;
  testDeps = {
    pkg-config = tvp.packages.pkg-config;
    perl = tvp.packages.perl_5;
  };
}
