{ tvp, ... }:
tvp.lib.package {
  pname = "libultrahdr";

  versions = [
    {
      builder = ./build.nix;
      deps.jpeg = tvp.packages.libjpeg-turbo;
      releases."2.0.2" = "sha256-qo0ZO7iHw0jEGXgFEd0Ds3T04Hr4gSttP4DIU3zx7yw=";
    }
  ];

  source = tvp.lib.sources.archive {
    url = version: "https://codeload.github.com/google/libultrahdr/tar.gz/refs/tags/v${version}";
    discovery = {
      type = "git-tags";
      url = "https://github.com/google/libultrahdr";
      prefix = "v";
      include = version: builtins.match "[0-9]+\\.[0-9]+\\.[0-9]+" version != null;
    };
  };
  tests = import ./tests.nix;
}
