{ tvp, ... }:
tvp.lib.package {
  pname = "libxcb";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        pkgConfig = tvp.packages.pkg-config;
        xcb-proto = tvp.packages.xcb-proto_1;
        libxau = tvp.packages.libxau_1;
        libxdmcp = tvp.packages.libxdmcp_1;
        xorgproto = tvp.packages.xorgproto;
        generatorPython = tvp.packages.python_3;
      };
      releases."1.17.0" = "sha256-WZ6/mZZxD+pxYi5uGE86itW0PQ5fqMTkBxI8iKWabVU=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://xcb.freedesktop.org/dist/";
    archive = "libxcb-{version}.tar.xz";
  };
  tests = import ./tests/owned.nix;
}
