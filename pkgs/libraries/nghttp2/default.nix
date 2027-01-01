{ pkgs, tvp }:
tvp.lib.package {
  pname = "nghttp2";

  versions = [
    {
      builder = ./build-1.70.0-native.nix;
      releases = {
        "1.70.0" = "sha256-4FyxOI6so4MK3tTM8gBEtuGsGmFBHcyhGwQ3xChci8I=";
      };
    }
    {
      builder = ./build-1.72.0.nix;
      deps = {
        jansson = tvp.packages.jansson_2;
        openssl = tvp.packages.openssl;
      };
      dependencyNames =
        spec:
        pkgs.lib.optionals spec.buildFeatures.hpackTools [
          "jansson"
          "openssl"
        ];
      releases."1.72.0" = "sha256-GcDZBlGPW92D0VpoI4DF/q2lGvcZuoAGDQ2Ldw7n724=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/nghttp2/nghttp2/releases/download/v${version}/nghttp2-${version}.tar.xz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/nghttp2/nghttp2";
      prefix = "v";
      include = version: builtins.match "[0-9]+(\\.[0-9]+)+" version != null;
    };
  };
  tests = import ./tests;

  profiles.lib-only = {
    versions."1.72.0".opts.hpackTools = false;
  };
}
