{ tvp, ... }:
tvp.lib.package {
  pname = "redis";

  versions = [
    {
      builder = ./build-8.10.3.nix;
      deps = {
        openssl = tvp.packages.openssl_3;
        zstd = tvp.packages.zstd_1;
      };
      releases = {
        "8.10.3" = "sha256-7d53j2ve51geQvwTnKngfigiISCS91AfmZiWVuNinQI=";
        "8.12.0" = "sha256-sBAKh5stRdyX2P2pQRJ2CdZI+JEwCNsbZaL3KorjbIs=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://download.redis.io/releases/";
    archive = "redis-{version}.tar.gz";
    discovery.include = version: builtins.match "[0-9]+[.][0-9]+[.][0-9]+" version != null;
  };
  tests = import ./tests.nix;
}
