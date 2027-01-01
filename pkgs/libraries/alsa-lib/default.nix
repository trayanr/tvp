{ tvp, ... }:
tvp.lib.package {
  pname = "alsa-lib";

  versions = [
    {
      builder = ./build.nix;

      releases."1.2.16.1" = "sha256-90Dbf0iCVZRP/UQoQW7jOQqWdChWkWQz30aMKBQ2SA4=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.alsa-project.org/files/pub/lib/";
    archive = "alsa-lib-{version}.tar.bz2";
  };
  tests = import ./tests/owned.nix;
  testDeps.pkgConfig = tvp.packages.pkg-config;
}
