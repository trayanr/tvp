{ pkgs, tvp }:
tvp.lib.php.extension {
  inherit tvp;
  name = "ftp";
  bundled = import ../bundled-releases.nix {
    inherit pkgs tvp;
    minPHP = "8.2";
    builder = ./build.nix;
    deps = release: {
      # Use the same TVP OpenSSL provider as the matching PHP build.
      openssl = release.def.deps.openssl;
    };
  };
  phpPolicy.kind = "bundled";
  testDeps.opensslCli = tvp.packages.openssl;
  tests = import ./tests.nix { inherit tvp; };
  meta = {
    description = "PHP extension for FTP and FTP over TLS";
    homepage = "https://www.php.net/manual/en/book.ftp.php";
    license = pkgs.lib.licenses.php301;
  };
}
