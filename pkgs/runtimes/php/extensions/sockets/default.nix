{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "sockets";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ../build-bundled.nix;
    deps = { };
    opts.configureOptions = [ "--enable-sockets" ];
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP extension for low-level socket operations";
    homepage = "https://www.php.net/manual/en/book.sockets.php";
    license = pkgs.lib.licenses.php301;
  };
}
