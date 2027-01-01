{ tvp, ... }:
tvp.lib.package {
  pname = "libjpeg-turbo";

  versions = [
    {
      builder = ./build.nix;
      releases."3.2.1" = "sha256-wnrXKmjaFRF3kpqpaa53Oi2lrCr5zpRgeTFP2sjOzn8=";
    }
    {
      builder = ./build.nix;
      deps.zlib = tvp.packages.zlib_1;
      opts.buildFeatures = {
        static = true;
        commandLine = true;
      };
      releases."3.2.2" = "sha256-bUfCtWeQRRwRinpdapBceg8MpRunrer1Mh9XbZXtOFo=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/libjpeg-turbo/libjpeg-turbo/releases/download/${version}/libjpeg-turbo-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/libjpeg-turbo/libjpeg-turbo.git";
      include = version: builtins.match "[0-9]+([.][0-9]+)+" version != null;
    };
  };
  tests = import ./tests.nix;

  profiles = {
    jpeg7 = {
      versions."3.2.2".opts.jpegABI = 70;
    };
    jpeg8 = {
      versions."3.2.2".opts.jpegABI = 80;
    };
  };
}
