{ tvp, ... }:
let
  earlier = import ../../../bases/source-gnu { };
  testDeps = {
    diffutils = earlier.tools.diffutils;
    perl = earlier.tools.perl;
  };
in
tvp.lib.package {
  pname = "less";
  inherit testDeps;

  versions = [
    {
      builder = ./build-710-current.nix;
      deps = {
        ncurses = tvp.packages.ncurses_6;
        pcre2 = tvp.packages.pcre2_10;
      };
      patches = [
        {
          file = ./patches/bulk-preprocessor-errors.patch;
          reason = "With explicit --show-preproc-error and captured output, report preprocessor failures on stderr and return nonzero; keep interactive/default fallback behavior.";
        }
      ];
      releases = {
        "710" = "sha256-0QCPt43K4TI92rZkvLNSph8CKxsTG9gBhUjgIdl17Ho=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.greenwoodsoftware.com/less/";
    archive = "less-{version}.tar.gz";
    discovery = {

      url = "https://www.greenwoodsoftware.com/less/download.html";
      pattern = "less-[0-9]+\\.tar\\.gz";
      normalise =
        file:
        let
          m = builtins.match "less-([0-9]+)\\.tar\\.gz" file;
        in
        if m == null then null else builtins.head m;
      include = version: builtins.match "[0-9]+" version != null;
    };
  };
  tests = import ./tests;
}
