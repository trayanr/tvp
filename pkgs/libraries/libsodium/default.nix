{ tvp, ... }:
tvp.lib.package {
  pname = "libsodium";

  versions = [
    {
      builder = ./build.nix;
      releases = {
        "1.0.22" = "sha256-rb3Y8WFJ6BrGB4oDrKb8A7WSuJ73te2DhBwIYZG+M0k=";
        "1.0.23" = "sha256-ekO5dWjTprbb/hzO+PE6egoE2OwGSZwDUwFNW/5HrfQ=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://download.libsodium.org/libsodium/releases/";
    archive = "libsodium-{version}.tar.gz";
    discovery.include = version: builtins.match "[0-9]+([.][0-9]+)+" version != null;
  };
  tests = import ./tests.nix;
}
