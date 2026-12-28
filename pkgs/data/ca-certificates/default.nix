{ tvp, ... }:
let
  testDeps = {
    diffutils = tvp.packages.diffutils;
    openssl = tvp.packages.openssl_4;
    grep = tvp.packages.gnugrep;
    findutils = tvp.packages.findutils;
  };
in
tvp.lib.package {
  pname = "ca-certificates";
  inherit testDeps;

  versions = [
    {
      builder = ./build-2026-10-20-current.nix;
      releases = {
        "2026-10-20" = "sha256-eW8Tib/qE8DtePZjt2W6r/VKUI5Ug3hr1uznPF4+PL4=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://curl.se/ca/";
    archive = "cacert-{version}.pem";
  };
  tests = import ./tests;
}
