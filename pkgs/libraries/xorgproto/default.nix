{ tvp, ... }:
tvp.lib.package {
  pname = "xorgproto";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        pkgConfig = tvp.packages.pkg-config;
      };
      releases."2026.1" = "sha256-+b/kqe2MirnSo7DUl5fwRgUtrdBreotF2/+v+xN+gpA=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.x.org/releases/individual/proto/";
    archive = "xorgproto-{version}.tar.xz";
  };
  tests = import ./tests/owned.nix;
}
