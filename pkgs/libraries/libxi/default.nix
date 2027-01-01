{ tvp, ... }:
tvp.lib.package {
  pname = "libxi";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        pkgConfig = tvp.packages.pkg-config;
        libx11 = tvp.packages.libx11_1;
        libxext = tvp.packages.libxext_1;
        libxfixes = tvp.packages.libxfixes_6;
        xorgproto = tvp.packages.xorgproto;
        xtrans = tvp.packages.xtrans_1;
        libxcb = tvp.packages.libxcb_1;
        libxau = tvp.packages.libxau_1;
        libxdmcp = tvp.packages.libxdmcp_1;
      };
      releases."1.8.4" = "sha256-3dYFe4mpGQO8L4hNVchGdECQaUXkgsNlRyYN/yhmGvw=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.x.org/releases/individual/lib/";
    archive = "libXi-{version}.tar.xz";
  };
  tests = import ./tests/owned.nix;
}
