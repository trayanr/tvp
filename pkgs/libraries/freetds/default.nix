{ tvp, ... }:
tvp.lib.package {
  pname = "freetds";

  versions = [
    {
      builder = ./build.nix;
      deps.openssl = tvp.packages.openssl_3;
      releases."1.5.21" = "sha256-NDxpNhgBKDgYdQ1m+CSmVfTEg0RkPrJT4rErLc9QoOc=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.freetds.org/files/stable/";
    archive = "freetds-{version}.tar.gz";
    discovery.include = version: builtins.match "[0-9]+(\\.[0-9]+){2}" version != null;
  };
  tests = import ./tests.nix;
}
