{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "calendar";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ../build-bundled.nix;
    deps = { };
    opts.configureOptions = [ "--enable-calendar" ];
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP extension for converting between calendar systems";
    homepage = "https://www.php.net/manual/en/book.calendar.php";
    license = pkgs.lib.licenses.php301;
  };
}
