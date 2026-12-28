{ tvp, ... }:
let
  earlier = import ../../../bases/source-gnu { };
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
        timezoneData = tvp.lib.packages.withConstraint {
          category = "artifact";
          reason = "Zoneinfo data oracle for upstream gnulib Europe/Paris tests.";
        } tvp.packages.tzdata;
      };
      releases = {
        "9.5" = "sha256-zTKO3qyS9qZl3p8yPJO3Eq8YWLwuDYjz9xAEaUcKG4o=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://mirrors.kernel.org/gnu/coreutils/";
    archive = "coreutils-{version}.tar.xz";
  };
  tests = import ./tests;
}
