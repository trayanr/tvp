{ tvp, ... }:
let
  shellPatch = {
    file = ./patches/subprocess-shell.patch;
    reason = "Store-layout adaptation: subprocess shell commands use the declared Bash instead of the host /bin/sh, which is absent in Nix build sandboxes.";
  };
in
tvp.lib.package {
  pname = "python-minimal";

  versions = [
    {
      builder = ./build.nix;
      patches = [ shellPatch ];
      releases."3.12.5" = "sha256-+oouEsXmILCfU+ZbzYdVDS5aHi4Ev4upkdzFUROHY5c=";
    }
    {
      builder = ./build.nix;
      patches = [
        shellPatch
        {
          file = ../python/patches/static-embed-pkgconfig.patch;
          reason = "Export libm for installed static embedding consumers.";
        }
      ];
      releases = {
        "3.14.11" = "sha256-cAtlRMOdq1jc3i2TWOd6NAiZWqG/n6brURBUMv5OYzU=";
        "3.15.3" = "sha256-VmYvmqQQ4Ed5d7IdzaX4GITl4Ag8kV5yWdL0zN5Psag=";
      };
    }
  ];

  profiles.free-threaded.versions = {
    "3.14.11".opts.buildFeatures.freeThreaded = true;
    "3.15.3".opts.buildFeatures.freeThreaded = true;
  };

  source = tvp.lib.sources.archive {
    url = version: "https://www.python.org/ftp/python/${version}/Python-${version}.tar.xz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/python/cpython";
      prefix = "v";
      include = version: builtins.match "[0-9]+(\\.[0-9]+)+" version != null;
    };
  };
  tests = import ./tests/installed.nix;
  testDeps = {
    glibc = tvp.packages.glibc_2;
    pkg-config = tvp.packages.pkg-config;
  };
}
