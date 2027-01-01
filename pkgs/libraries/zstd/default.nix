{ pkgs, tvp }:
let
  full = tvp.bases.gcc_16.full;
  variantBase = full.override {
    tools = {
      bash = tvp.packages.bash;
      coreutils = tvp.packages.coreutils;
      gnumake = tvp.packages.gnumake;
      gnutar = tvp.packages.gnutar;
      gzip = tvp.packages.gzip;
      sed = tvp.packages.gnused;
      grep = tvp.packages.gnugrep;
      diffutils = tvp.packages.diffutils;
      python = tvp.packages.python-build_3;
      patchelf = tvp.packages.patchelf_0;
    };
  };
  testDeps = {
    gzip = tvp.packages.gzip;
    python = tvp.packages.python_3;
  };
in
tvp.lib.package {
  pname = "zstd";
  inherit testDeps;

  versions = [
    {
      builder = ./build-1.5.6-native.nix;
      deps = {
        zlib = tvp.packages.zlib_1;
        xz = tvp.packages.xz_5;

      };
      releases = {
        "1.5.6" = "sha256-jCngbPQqrMHq/EB3ri7Gxvy5amJhV+BZPV6Co0/UA8E=";
      };
    }
    {
      builder = ./build-1.5.7-native.nix;
      deps = {
        zlib = tvp.packages.zlib_1;
        xz = tvp.packages.xz_5;

      };
      releases = {
        "1.5.7" = "sha256-6zPlH0mhXgI5UM14Jcp0pKK0Pbg1SCWsJPwbfuCeb6M=";
      };
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version: "https://github.com/facebook/zstd/releases/download/v${version}/zstd-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/facebook/zstd";
      normalise = tag: if pkgs.lib.hasPrefix "v" tag then pkgs.lib.removePrefix "v" tag else null;
      include = version: builtins.match "[0-9]+\\.[0-9]+\\.[0-9]+" version != null;
    };
  };
  tests = import ./tests;

  profiles.build-steps = {
    base = variantBase;
    versions."1.5.7".deps = {
      zlib = tvp.packages.zlib_1;
      xz = tvp.packages.xz_5;
      binutils = full.compiler.bintools;
    };
  };
}
