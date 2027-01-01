{ pkgs, tvp, ... }:
tvp.lib.php.extension {
  inherit tvp;
  name = "pdo_dblib";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps.freetds = tvp.packages.freetds_1;
  };
  phpPolicy = {
    kind = "bundled";
    requirements = {
      min = "5.1";
      reason = "PDO_DBLIB first shipped with PHP 5.1. Each module uses its own PHP release's source and SDK.";
      source = "https://github.com/php/php-src/tree/php-5.1.6/ext/pdo_dblib";
    };
  };
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP PDO driver for Sybase and Microsoft SQL Server via FreeTDS";
    homepage = "https://www.php.net/manual/en/ref.pdo-dblib.php";
    license = pkgs.lib.licenses.php301;
  };
}
