{ tvp, ... }:
tvp.lib.package {
  pname = "libgpg-error";

  versions = [
    {
      builder = ./build.nix;
      deps = { inherit (tvp.packages) gettext texinfo; };
      releases."1.61" = "sha256-eoVBPyvDVPT4qoMrcYrxIuSJZeng65AS7mWcE8Y4XJM=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://gnupg.org/ftp/gcrypt/libgpg-error/";
    archive = "libgpg-error-{version}.tar.bz2";
  };
  tests = import ./tests.nix;
}
