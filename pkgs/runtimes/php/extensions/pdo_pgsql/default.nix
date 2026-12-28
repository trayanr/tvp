{ pkgs, tvp }:
let
  postgresql = tvp.packages.postgresql_16;
in
tvp.lib.php.extension {
  inherit tvp;
  name = "pdo_pgsql";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps = {
      inherit postgresql;
      inherit (postgresql.specification) openssl krb5 keyutils;
    };
  };
  phpPolicy = {
    kind = "bundled";
    requirements = {
      min = "5.1";
      reason = "The bundled PDO PostgreSQL driver first shipped with PHP 5.1.";
      source = "https://github.com/php/php-src/tree/php-5.1.0/ext/pdo_pgsql";
    };
  };
  tests = import ./tests.nix { inherit tvp; };
  testDeps.postgresql = postgresql;
  meta = {
    description = "PHP PDO driver for PostgreSQL";
    homepage = "https://www.php.net/manual/en/ref.pdo-pgsql.php";
    license = pkgs.lib.licenses.php301;
  };
}
