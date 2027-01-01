{ tvp, ... }:
tvp.lib.package {
  pname = "libxau";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        pkgConfig = tvp.packages.pkg-config;
        xorgproto = tvp.packages.xorgproto;
      };
      releases = {
        "1.0.10" = "sha256-i+bykjNNL4fluRnAAeFJqf3CcAXWs+BThirG678aDAo=";
        "1.0.11" = "sha256-8/oygvVXDD9r1iAkRDjb+91YD8gPAvVJWHoPirMpu+s=";
        "1.0.12" = "sha256-dNDk36PTmtiTnpm9o39ZZ6ulKCEQdoKEZNJ3fUd/wPs=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.x.org/releases/individual/lib/";
    archive = "libXau-{version}.tar.xz";
  };
  tests = import ./tests/owned.nix;
}
