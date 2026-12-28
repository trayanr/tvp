{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "exif";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ../build-bundled.nix;
    deps = { };
    opts.configureOptions = [ "--enable-exif" ];
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP extension for reading image metadata";
    homepage = "https://www.php.net/manual/en/book.exif.php";
    license = pkgs.lib.licenses.php301;
  };
}
