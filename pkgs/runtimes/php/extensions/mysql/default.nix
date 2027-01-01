{
  pkgs,
  tvp,
  name,
}:
let
  needsMysqlnd = name != "mysqlnd";
  introduction =
    {
      mysqlnd = {
        php = "5.3";
        tag = "5.3.29";
      };
      mysqli = {
        php = "5.0";
        tag = "5.0.5";
      };
      pdo_mysql = {
        php = "5.1";
        tag = "5.1.6";
      };
    }
    .${name};
in
tvp.lib.php.extension {
  inherit tvp name;
  requires = pkgs.lib.optional needsMysqlnd "mysqlnd";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
  };
  phpPolicy = {
    kind = "bundled";
    requirements = {
      min = introduction.php;
      reason = "${name} first shipped with PHP ${introduction.php}. Each module uses its own PHP release's source and SDK.";
      source = "https://github.com/php/php-src/tree/php-${introduction.tag}/ext/${name}";
    };
  };
  tests = import ./tests.nix { inherit pkgs tvp; };
  testDeps = pkgs.lib.optionalAttrs needsMysqlnd { mariadb = tvp.packages.mariadb_10_11; };
  meta = {
    homepage = "https://www.php.net/manual/en/${
      if name == "pdo_mysql" then "ref.pdo-mysql" else "book.${name}"
    }.php";
    license = pkgs.lib.licenses.php301;
  };
}
