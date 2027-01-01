{ tvp, ... }:
tvp.lib.package {
  pname = "bash";

  versions = [
    {
      builder = ./build-5.2.37.nix;
      deps.ncurses = tvp.packages.ncurses_6;
      releases."5.2.37" = "sha256-lZmyLs0dV4etfTt78MWfMSszltHigRdd0fikAU2mIf8=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://mirrors.kernel.org/gnu/bash/";
    archive = "bash-{version}.tar.gz";
  };
  tests = import ./tests/installed.nix;
}
