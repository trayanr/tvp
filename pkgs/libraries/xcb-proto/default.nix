{ tvp, ... }:
tvp.lib.package {
  pname = "xcb-proto";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        pkgConfig = tvp.packages.pkg-config;
        generatorPython = tvp.packages.python_3;
      };
      releases."1.17.0" = "sha256-LBus0hEPR5n3TebrtxS5TPb4D7ESMWsSGUgP0iViFIw=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://xcb.freedesktop.org/dist/";
    archive = "xcb-proto-{version}.tar.xz";
  };
  tests = import ./tests/owned.nix;
}
