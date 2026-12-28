{ tvp, ... }:
tvp.lib.package {
  pname = "libxdmcp";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        pkgConfig = tvp.packages.pkg-config;
        xorgproto = tvp.packages.xorgproto;
      };
      releases = {
        "1.1.4" = "sha256-Lc5cwxf48LSE7DR9h9gdVSzb67F4vRPF2Bk7a3zWrQA=";
        "1.1.5" = "sha256-2KUiKCjDratwrfaaVYPx0y617OBDBPf4OStqNTqiIow=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.x.org/releases/individual/lib/";
    archive = "libXdmcp-{version}.tar.xz";
  };
  tests = import ./tests/owned.nix;
}
