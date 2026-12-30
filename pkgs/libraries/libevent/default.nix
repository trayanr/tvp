{ tvp }:
let
  pname = "libevent";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        deps = {
          doxygen = tvp.packages.doxygen;
          openssl = tvp.packages.openssl;
          python = tvp.packages.python_3;
        };
      };
      releases."2.1.13" = "sha256-9+k4O4wLqoG2h+W17swBvu+vGxm2QVHZXtYWR/56MVw=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version:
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
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.libevent = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
