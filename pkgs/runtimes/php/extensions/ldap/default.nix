{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "ldap";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps.openldap = tvp.packages.openldap;
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "LDAP directory client for PHP";
    homepage = "https://www.php.net/manual/en/book.ldap.php";
    license = pkgs.lib.licenses.php301;
  };
}
