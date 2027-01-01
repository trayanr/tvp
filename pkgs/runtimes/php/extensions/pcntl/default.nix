{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "pcntl";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ../build-bundled.nix;
    deps = { };
    opts.configureOptions = [ "--enable-pcntl" ];
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP extension for Unix process control";
    homepage = "https://www.php.net/manual/en/book.pcntl.php";
    license = pkgs.lib.licenses.php301;
  };
}
