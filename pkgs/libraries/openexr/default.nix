{ tvp, ... }:
tvp.lib.package {
  pname = "openexr";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        imath = tvp.packages.imath;
        zstd = tvp.packages.zstd_1;
      };
      releases."3.5.5" = "sha256-ZmmehKMft4dGHw/b7/dQdHmuQJYRnToSZw+brtuCiOs=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/AcademySoftwareFoundation/openexr/releases/download/v${version}/openexr-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/AcademySoftwareFoundation/openexr";
      prefix = "v";
    };
  };
  tests = import ./tests.nix;
}
