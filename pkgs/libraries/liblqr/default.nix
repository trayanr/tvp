{ tvp, ... }:
tvp.lib.package {
  pname = "liblqr";

  versions = [
    {
      builder = ./build.nix;
      deps.glib = tvp.packages.glib;
      releases."0.4.3" = "sha256-hi/FzsqpbTjU2Secim+/wnY5PwVIkJ7gkS5B31mJRHE=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version: "https://liblqr.wdfiles.com/local--files/en:download-page/liblqr-1-${version}.tar.bz2";
    discovery = {
      type = "git-tags";
      url = "https://github.com/carlobaldassi/liblqr.git";
      prefix = "v";
      include = version: builtins.match "[0-9]+\\.[0-9]+\\.[0-9]+" version != null;
    };
  };
  tests = import ./tests.nix;
}
