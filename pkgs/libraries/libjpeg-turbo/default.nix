{ pkgs, tvp }:
let
  pname = "libjpeg-turbo";
  versionTable = tvp.lib.packages.mkTable [
    {
      def.builder = ./build.nix;
      releases."3.2.1" = "sha256-wnrXKmjaFRF3kpqpaa53Oi2lrCr5zpRgeTFP2sjOzn8=";
    }
    {
      def = {
        builder = ./build.nix;
        deps.zlib = tvp.packages.zlib_1;
        opts.buildFeatures = {
          static = true;
          commandLine = true;
        };
      };
      releases."3.2.2" = "sha256-bUfCtWeQRRwRinpdapBceg8MpRunrer1Mh9XbZXtOFo=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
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
  };
  canonical = tvp.lib.packages.mkVersions family;
  variants = tvp.lib.packages.mkVariants (
    family
    // {
      inherit pkgs;
      profiles = {
        jpeg7 = {
          inherit (family.versionTable."3.2.2".def) base;
          versions."3.2.2".opts.jpegABI = 70;
        };
        jpeg8 = {
          inherit (family.versionTable."3.2.2".def) base;
          versions."3.2.2".opts.jpegABI = 80;
        };
      };
    }
  );
in
{
  recipes.${pname} = family;
  inherit canonical variants;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
