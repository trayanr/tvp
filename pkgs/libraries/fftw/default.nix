{ tvp, ... }:
tvp.lib.package {
  pname = "fftw";

  versions = [
    {
      builder = ./build.nix;
      releases."3.3.11" = "sha256-VjDCTN6zOxMWEvfrSxqZNCNHVPnziP+GF0WNC+byOaE=";
    }
  ];

  source = tvp.lib.sources.archive {
    url = version: "https://fftw.org/fftw-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/FFTW/fftw3.git";
      prefix = "fftw-";
      include = version: builtins.match "3\\.[0-9]+\\.[0-9]+" version != null;
    };
  };
  tests = import ./tests.nix;
}
