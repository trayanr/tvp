{ tvp, ... }:
tvp.lib.package {
  pname = "libpng";

  versions = [
    {
      builder = ./build.nix;
      deps.zlib = tvp.packages.zlib_1;
      releases."1.6.59" = "sha256-2A3So4o3+APLm2rHsUvW503cO2VHgKg4C9+TUj/bQ4k=";
    }
  ];

  source = tvp.lib.sources.archive {
    url = version: "https://download.sourceforge.net/libpng/libpng-${version}.tar.xz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/pnggroup/libpng.git";
      prefix = "v";
      include = version: builtins.match "[0-9]+([.][0-9]+)+" version != null;
    };
  };
  tests = import ./tests.nix;
}
