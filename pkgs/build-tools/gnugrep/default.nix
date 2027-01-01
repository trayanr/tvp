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
  pname = "gnugrep";

  versions = [
    {
      builder = ./build-3.11.nix;
      deps = {
        pcre2 = tvp.packages.pcre2_10;
      };
      releases = {
        "3.11" = "sha256-HbKu3eidDepCsW2VKPiUyNFdrk4ZC1muzHj1qVEnbqs=";
      };
    }
    {
      builder = ./build-3.12.nix;
      deps = {
        pcre2 = tvp.packages.pcre2_10;
      };
      releases = {
        "3.12" = "sha256-JkmyfA6Q5jLq3NdXvgbG6aT0jZQd5R58D4P/dkCKB7k=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://mirrors.kernel.org/gnu/grep/";
    archive = "grep-{version}.tar.xz";
    discovery = {

      # Capture the entire filename, including suffixes, before validating it.
      pattern = ''[^"<>/[:space:]]+\.tar\.[^"<>/[:space:]]+'';
      normalise =
        file:
        let
          archive = builtins.match "grep-([0-9]+(\\.[0-9]+)+)\\.tar\\.(gz|bz2|xz)" file;
        in
        if archive == null then null else builtins.head archive;
    };
  };
  tests = import ./tests;
  testDeps = {
    inherit locale;
  };
}
