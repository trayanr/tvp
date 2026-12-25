{ tvp, ... }:
let
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        deps = {
          pkg-config = tvp.packages.pkg-config;
          openssl = tvp.packages.openssl;
          zlib = tvp.packages.zlib_1;
          dnssd = tvp.packages.libdns_sd;
        };
        patches = [
          {
            file = ./patches/testfile-explicit-search-path.patch;
            reason = "Upstream file tests assume /bin/cat. Keep single-directory and path-list searches against explicitly declared sandbox Coreutils.";
          }
        ];
      };
      releases."2.4.20" = "sha256-q02c1/PlgGAJHSsklyIj1kAWdfEcSbZav09u8x3qIv8=";
    }
    {
      def = {
        builder = ./build.nix;
        deps = {
          pkg-config = tvp.packages.pkg-config;
          openssl = tvp.packages.openssl;
          zlib = tvp.packages.zlib_1;
          dnssd = tvp.packages.libdns_sd;
          krb5 = tvp.packages.krb5_1;
        };
        opts.installStatic = true;
        patches = [
          {
            file = ./patches/testfile-explicit-search-path.patch;
            reason = "Upstream file tests assume /bin/cat. Keep single-directory and path-list searches against explicitly declared sandbox Coreutils.";
          }
        ];
      };
      releases."2.4.21" = "sha256-fsSM8qgYJmox+MOMtMmGxon3d2YF3oOzUqVecoG+pw8=";
    }
  ];
  pname = "libcups";
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url =
        version:
        "https://github.com/OpenPrinting/cups/releases/download/v${version}/cups-${version}-source.tar.gz";
      discovery = {
        type = "git-tags";
        url = "https://github.com/OpenPrinting/cups";
        prefix = "v";
        include = version: builtins.match "[0-9]+(\\.[0-9]+)+" version != null;
      };
    };
    tests = import ./tests/owned.nix;

  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.libcups = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
