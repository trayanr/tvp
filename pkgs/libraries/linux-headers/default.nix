{ tvp, ... }:
tvp.lib.package {
  pname = "linux-headers";

  versions = [
    {
      builder = ./build-6.9-native.nix;

      releases = {
        "6.9" = "sha256-JPoB+5icej4oRT8Rd5kWhxN2bhGcU4HawwEV8Y8mgUk=";
        "6.18.70" = "sha256-kiJhgLKuu5KlDnGEL4TZTQMqxbvKOK27n9l13eukwxw=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://cdn.kernel.org/pub/linux/kernel/v6.x/";
    archive = "linux-{version}.tar.xz";
  };
  tests = import ./tests;
}
