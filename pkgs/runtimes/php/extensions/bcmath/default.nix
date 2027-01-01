{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "bcmath";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ../build-bundled.nix;
    deps = { };
    opts.configureOptions = [ "--enable-bcmath" ];
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP extension for arbitrary-precision decimal arithmetic";
    homepage = "https://www.php.net/manual/en/book.bc.php";
    license = pkgs.lib.licenses.php301;
  };
}
