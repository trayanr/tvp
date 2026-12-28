{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "intl";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps.icu = tvp.packages.icu_74;
  };
  phpPolicy = {
    kind = "bundled";
    requirements = {
      min = "5.3.0";
      reason = "PHP first bundled intl in 5.3.0.";
      source = "https://github.com/php/php-src/tree/php-5.3.0/ext/intl";
    };
  };
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP internationalization support through ICU";
    homepage = "https://www.php.net/manual/en/book.intl.php";
    license = pkgs.lib.licenses.php301;
  };
}
