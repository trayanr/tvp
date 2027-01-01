{ tvp, ... }:
tvp.lib.package {
  pname = "libtiff";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        jpeg = tvp.packages.libjpeg-turbo;
        inherit (tvp.packages)
          zlib
          zstd
          xz
          libwebp
          ;
      };
      releases."4.7.2" = "sha256-ZyvX0QruRgYXGvuGTzVwuDNA9qM+LBhtwFEvcUX/32o=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://download.osgeo.org/libtiff/";
    archive = "tiff-{version}.tar.gz";
  };
  tests = import ./tests.nix;
}
