{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "gmp";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps.gmp = tvp.packages.gmp_6;
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "Arbitrary-precision integer arithmetic with GNU MP";
    homepage = "https://www.php.net/manual/en/book.gmp.php";
    license = pkgs.lib.licenses.php301;
  };
}
