{ tvp, ... }:
tvp.lib.package {
  pname = "libice";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        pkgConfig = tvp.packages.pkg-config;
        xorgproto = tvp.packages.xorgproto;
        xtrans = tvp.packages.xtrans_1;
      };
      releases."1.1.2" = "sha256-l05O1BQiXrPHFphd+XCfTajSKmeiiQBmvG38ia0phiU=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.x.org/releases/individual/lib/";
    archive = "libICE-{version}.tar.xz";
  };
  tests = import ./tests/owned.nix;
}
