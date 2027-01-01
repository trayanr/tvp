{ tvp, ... }:
tvp.lib.package {
  pname = "libgcrypt";

  versions = [
    {
      builder = ./build.nix;
      deps = { inherit (tvp.packages) libgpg-error texinfo; };
      releases."1.12.4" = "sha256-139o9Ih5UQ55ovZZd8zGiYF4HqCSPlvf+sKhk+o9Zg4=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://gnupg.org/ftp/gcrypt/libgcrypt/";
    archive = "libgcrypt-{version}.tar.bz2";
  };
  tests = import ./tests.nix;
}
