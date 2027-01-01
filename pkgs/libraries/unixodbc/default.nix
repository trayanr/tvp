{ tvp, ... }:
tvp.lib.package {
  pname = "unixodbc";

  versions = [
    {
      builder = ./build.nix;

      releases."2.3.14" = "sha256-TigU3j4B/DCwufdeg7taupGrA4TulRKGUEu3AgVSR3E=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.unixodbc.org/";
    archive = "unixODBC-{version}.tar.gz";
  };
  tests = import ./tests.nix;
}
