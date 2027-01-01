{ tvp, ... }:
let
  testBase = tvp.bases.gcc_16.full;
  locale =
    (tvp.lib.tests.fixtures.forBase {
      builder = tvp.builder;
      base = testBase;
    }).gnuLocale;
in
tvp.lib.package {
  pname = "findutils";

  versions = [
    {
      builder = ./build-4.10.0.nix;
      deps = {
        coreutils = tvp.packages.coreutils;
      };
      releases = {
        "4.10.0" = "sha256-E4fgtn/yR9Kr3pmPkN+/cMFJE5Glnd/suK5ph4nwpPU=";
      };
    }
    {
      builder = ./build-4.11.0.nix;
      deps = {
        coreutils = tvp.packages.coreutils;
      };
      releases = {
        "4.11.0" = "sha256-v9GcsGzHHzNS1WfpAoTYzawCrIl3S76t8LUzsMEUMv0=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://mirrors.kernel.org/gnu/findutils/";
    archive = "findutils-{version}.tar.xz";
    discovery = {

      pattern = "findutils-[0-9][^\"]*\\.tar\\.(gz|bz2|xz|lz)";
      # Multiple archive formats describe the same numeric release. The
      # directory-index adapter deduplicates the normalised versions.
      normalise =
        file:
        let
          matched = builtins.match "findutils-([0-9]+(\\.[0-9]+)+)\\.tar\\.(gz|bz2|xz|lz)" file;
        in
        if matched == null then null else builtins.head matched;
      include = version: builtins.match "[0-9]+(\\.[0-9]+)+" version != null;
    };
  };
  tests = import ./tests;
  testDeps = {
    inherit locale;
  };
}
