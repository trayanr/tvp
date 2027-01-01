{ tvp, ... }:
tvp.lib.package {
  pname = "binutils";

  versions = [
    {
      builder = ./build-2.42-current.nix;
      deps = {

        zlib = tvp.packages.zlib;
        zstd = tvp.packages.zstd;
        perl = tvp.packages.perl;
        bison = tvp.packages.bison;
        texinfo = tvp.packages.texinfo;
      };
      opts.cStandard = "gnu17";
      releases = {
        "2.42" = "sha256-9uTUH9X8d4sGt4kUV7NiDaXs6hAGxqSkGumYEJ+FqAA=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://mirrors.kernel.org/gnu/binutils/";
    archive = "binutils-{version}.tar.xz";
    discovery = {

      pattern = "binutils-[0-9][^\"]*\\.tar\\.xz";
      normalise = tvp.lib.versions.fromArchiveName {
        prefix = "binutils-";
        suffixes = [ ".tar.xz" ];
      };
      include = version: builtins.match "[0-9]+\\.[0-9]+(\\.[0-9]+)?" version != null;
    };
  };
  tests = import ./tests;
}
