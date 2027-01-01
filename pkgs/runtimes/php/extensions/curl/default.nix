{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "curl";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps = {
      curl = tvp.packages.curl;
    };
  };
  phpPolicy = {
    kind = "bundled";
  };
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP extension for libcurl transfers";
    homepage = "https://www.php.net/curl";
    license = pkgs.lib.licenses.php301;
  };
}
