{ pkgs, tvp }:
let
  postgresql = tvp.packages.postgresql_16;
in
tvp.lib.php.extension {
  inherit tvp;
  name = "pgsql";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps = {
      inherit postgresql;
      inherit (postgresql.specification) openssl krb5 keyutils;
    };
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  testDeps.postgresql = postgresql;
  meta = {
    description = "PHP native client for PostgreSQL";
    homepage = "https://www.php.net/manual/en/book.pgsql.php";
    license = pkgs.lib.licenses.php301;
  };
}
