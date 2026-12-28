{ tvp, ... }:
tvp.lib.package {
  pname = "x265";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        git = tvp.packages.git;
        numa = tvp.packages.numactl;
      };
      releases."4.3" = "sha256-g8U+TIu7jx4z7VnhCn1iHR14AcqFORDD60HwOLj/sSE=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/Multicorewareinc/x265/releases/download/${version}/x265_${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/Multicorewareinc/x265";
      include = version: builtins.match "[0-9]+\\.[0-9]+(\\.[0-9]+)?" version != null;
    };
  };
  tests = import ./tests.nix;
}
