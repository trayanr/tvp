{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "gd";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps = {
      zlib = tvp.packages.zlib_1;
      libpng = tvp.packages.libpng;
      libjpeg-turbo = tvp.packages.libjpeg-turbo;
      libwebp = tvp.packages.libwebp;
      freetype = tvp.packages.freetype;
    };
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "Image creation and processing with bundled libgd";
    homepage = "https://www.php.net/manual/en/book.image.php";
    license = pkgs.lib.licenses.php301;
  };
}
