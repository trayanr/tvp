{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "sysvsem";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ../build-bundled.nix;
    deps = { };
    opts.configureOptions = [ "--enable-sysvsem" ];
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP extension for System V semaphores";
    homepage = "https://www.php.net/manual/en/book.sem.php";
    license = pkgs.lib.licenses.php301;
  };
}
