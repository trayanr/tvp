{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "soap";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps = release: {
      libxml2 = tvp.lib.packages.withConstraint {
        reason = "Use the libxml2 selected by this PHP release.";
      } release.def.deps.libxml2;
    };
  };
  phpPolicy.kind = "bundled";
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP client and server for SOAP web services";
    homepage = "https://www.php.net/manual/en/book.soap.php";
    license = pkgs.lib.licenses.php301;
  };
}
