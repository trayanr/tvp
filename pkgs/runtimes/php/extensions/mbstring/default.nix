{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "mbstring";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps.oniguruma = tvp.packages.oniguruma_6_9;
  };
  phpPolicy = {
    kind = "bundled";
  };
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP multibyte text and regular expression support";
    homepage = "https://www.php.net/manual/en/book.mbstring.php";
    license = pkgs.lib.licenses.php301;
  };
}
