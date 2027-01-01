{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "gettext";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "GNU gettext message lookup using the PHP base's libc";
    homepage = "https://www.php.net/manual/en/book.gettext.php";
    license = pkgs.lib.licenses.php301;
  };
}
