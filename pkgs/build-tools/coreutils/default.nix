{ pkgs, tvp }:
let
  earlier = import ../../../bases/source-gnu { };
  pname = "coreutils";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-9.5-current.nix;
        deps = {

          gmp = tvp.packages.gmp_6;
          acl = tvp.packages.acl_2;
          timezoneData = tvp.lib.packages.withConstraint {
            category = "artifact";
            reason = "Zoneinfo data oracle for upstream gnulib Europe/Paris tests.";
          } tvp.packages.tzdata;
        };
      };
      releases = {
        "9.5" = "sha256-zTKO3qyS9qZl3p8yPJO3Eq8YWLwuDYjz9xAEaUcKG4o=";
      };
    }
    {
      def = {
        builder = ./build-9.13.nix;
        deps = {
          gmp = tvp.packages.gmp_6;
          acl = tvp.packages.acl_2;
          attr = tvp.packages.attr_2;
          openssl = tvp.packages.openssl;
          timezoneData = tvp.lib.packages.withConstraint {
            category = "artifact";
            reason = "Zoneinfo data oracle for upstream gnulib Europe/Paris tests.";
          } tvp.packages.tzdata;
        };
      };
      releases."9.13" = "sha256-EO7NaeJIo8eMgQOsvtso6qQOjUEfDyvHebocAW2qePk=";
    }
  ];
  testDeps = {
    locale =
      (tvp.lib.tests.fixtures.forBase {
        builder = tvp.builder;
        base = earlier.base;
      }).gnuLocale;
  };
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable testDeps;
    source = tvp.lib.sources.directory {
      url = "https://mirrors.kernel.org/gnu/coreutils/";
      archive = "coreutils-{version}.tar.xz";
    };
    tests = import ./tests;
  };
  canonical = tvp.lib.packages.mkVersions family;
  variants = tvp.lib.packages.mkVariants (
    family
    // {
      inherit pkgs;
      profiles = builtins.listToAttrs (
        map (layout: {
          name = "single-binary-${layout}";
          value = {
            inherit (family.versionTable."9.13".def) base;
            versions."9.13".opts.singleBinary = layout;
          };
        }) [ "shebangs" "symlinks" ]
      );
    }
  );
in
{
  recipes."coreutils" = family;
  inherit canonical variants;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
