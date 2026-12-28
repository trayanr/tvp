{ tvp, ... }:
tvp.lib.package {
  pname = "which";

  versions = [
    {
      builder = ./build-2.21-native.nix;

      releases = {
        "2.21" = "sha256-9KJFuUEks3fYtJZGv0IfkVXTaqdhS26/g3BdP/x26q0=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://mirrors.kernel.org/gnu/which/";
    archive = "which-{version}.tar.gz";
  };
  tests = import ./tests;
}
