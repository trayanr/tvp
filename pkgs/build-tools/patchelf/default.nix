{ tvp, ... }:
let
  full = tvp.bases.gcc_16.full;
  earlier = import ../../../bases/source-gnu { };
in
tvp.lib.package {
  pname = "patchelf";

  versions = [
    {
      builder = ./build-0.19.2-native.nix;
      deps = {
        cxxRuntime = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "Exact full source-GNU C++ runtime selected by the current driver; the public compiler consumes Patchelf.";
        } earlier.toolchain.runtime;
      };
      releases = {
        "0.19.2" = "sha256-1K2aTlxongkRnOLzCpSw6LT5jHhZASPqIWZeNMaSiAE=";
      };
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/NixOS/patchelf/releases/download/${version}/patchelf-${version}.tar.bz2";
    discovery = {
      type = "git-tags";
      url = "https://github.com/NixOS/patchelf";
      include = version: builtins.match "[0-9]+(\\.[0-9]+)+" version != null;
    };
  };
  tests = import ./tests;
}
