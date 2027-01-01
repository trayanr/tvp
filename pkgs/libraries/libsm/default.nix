{ tvp, ... }:
tvp.lib.package {
  pname = "libsm";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        pkgConfig = tvp.packages.pkg-config;
        libice = tvp.packages.libice_1;
        xorgproto = tvp.packages.xorgproto;
        xtrans = tvp.packages.xtrans_1;
      };
      releases."1.2.6" = "sha256-vnwKvbFcv9KaxiVzwcguh3+dQEetFTIefql9HkPYNb4=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.x.org/releases/individual/lib/";
    archive = "libSM-{version}.tar.xz";
  };
  tests = import ./tests/owned.nix;
}
