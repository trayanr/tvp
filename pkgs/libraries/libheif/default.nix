{ tvp, ... }:
tvp.lib.package {
  pname = "libheif";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        brotli = tvp.packages.brotli;
        libde265 = tvp.packages.libde265_1;
        jpeg = tvp.packages.libjpeg-turbo;
        png = tvp.packages.libpng_1;
        openjpeg = tvp.packages.openjpeg;
        tiff = tvp.packages.libtiff;
        webp = tvp.packages.libwebp;
        x265 = tvp.packages.x265_4;
        zlib = tvp.packages.zlib_1;
      };
      releases."1.23.7" = "sha256-90g+gYUD6mIkyIY+SlasAscIkCGphHLIEcEqoZ+vJHU=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/strukturag/libheif/releases/download/v${version}/libheif-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/strukturag/libheif";
      prefix = "v";
      include = version: builtins.match "[0-9]+\\.[0-9]+\\.[0-9]+" version != null;
    };
  };
  tests = import ./tests;
}
