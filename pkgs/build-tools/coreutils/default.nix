{ tvp, ... }:
let
  earlier = import ../../../bases/source-gnu { };
  timezoneData = tvp.lib.packages.withConstraint {
    category = "artifact";
    reason = "Zoneinfo data oracle for upstream gnulib Europe/Paris tests.";
  } tvp.packages.tzdata;
  testDeps = {
    locale =
      (tvp.lib.tests.fixtures.forBase {
        builder = tvp.builder;
        base = earlier.base;
      }).gnuLocale;
  };
in
tvp.lib.package {
  pname = "coreutils";
  inherit testDeps;

  versions = [
    {
      builder = ./build-9.5-current.nix;
      deps = {
        gmp = tvp.packages.gmp_6;
        acl = tvp.packages.acl_2;
        inherit timezoneData;
      };
      releases."9.5" = "sha256-zTKO3qyS9qZl3p8yPJO3Eq8YWLwuDYjz9xAEaUcKG4o=";
    }
    {
      builder = ./build-9.13.nix;
      deps = {
        gmp = tvp.packages.gmp_6;
        acl = tvp.packages.acl_2;
        attr = tvp.packages.attr_2;
        openssl = tvp.packages.openssl;
        inherit timezoneData;
      };
      releases."9.13" = "sha256-EO7NaeJIo8eMgQOsvtso6qQOjUEfDyvHebocAW2qePk=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://mirrors.kernel.org/gnu/coreutils/";
    archive = "coreutils-{version}.tar.xz";
  };
  tests = import ./tests;

  profiles = {
    single-binary-shebangs.versions."9.13".opts.singleBinary = "shebangs";
    single-binary-symlinks.versions."9.13".opts.singleBinary = "symlinks";
  };
}
