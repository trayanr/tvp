{ tvp, ... }:
tvp.lib.package {
  pname = "xtrans";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        pkgConfig = tvp.packages.pkg-config;
      };
      releases."1.6.0" = "sha256-+q/qFmvyRRoXPZ1ZM1KUDsZAQUXF0dpcITQjzk01npI=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.x.org/releases/individual/lib/";
    archive = "xtrans-{version}.tar.xz";
  };
  tests = import ./tests/owned.nix;
  testDeps.xorgproto = tvp.packages.xorgproto;
}
