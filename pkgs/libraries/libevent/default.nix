{ tvp, ... }:
tvp.lib.package {
  pname = "libevent";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        doxygen = tvp.packages.doxygen;
        openssl = tvp.packages.openssl;
        python = tvp.packages.python_3;
      };
      patches = [
        {
          file = ./patches/openssl-pkg-config.patch;
          reason = "Declare OpenSSL as a private pkg-config dependency so static consumers resolve it through the selected provider.";
        }
      ];
      releases."2.1.13" = "sha256-9+k4O4wLqoG2h+W17swBvu+vGxm2QVHZXtYWR/56MVw=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/libevent/libevent/releases/download/release-${version}-stable/libevent-${version}-stable.tar.gz";
    discovery = {
      type = "json-index";
      url = "https://api.github.com/repos/libevent/libevent/releases?per_page=100";
      scope = "Stable releases with gzip source archives published on GitHub";
      selector = ''
        .[]
        | select(.draft == false and .prerelease == false)
        | .tag_name as $tag
        | .assets[]
        | select(.name == ("libevent-" + ($tag | sub("^release-"; "")) + ".tar.gz"))
        | $tag | capture("^release-(?<version>[0-9]+[.][0-9]+[.][0-9]+)-stable$").version
      '';
    };
  };
  tests = import ./tests;
}
