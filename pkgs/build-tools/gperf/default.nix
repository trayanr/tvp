{ tvp, ... }:
tvp.lib.package {
  pname = "gperf";

  versions = [
    {
      builder = ./build.nix;
      releases = {
        "3.1" = "sha256-WIVGuUW7pLcLajphboC0q0ZuPzMCSjUvwhmBEs27OuI=";
        "3.2" = "sha256-4N2t67OWkGo+PkysL2l8jWq5Lf+l02WlvCPH1B0w72I=";
        "3.2.1" = "sha256-7VrTF4WOCputu62nDfQBlAAuFuiDSsJEkTB8iPlvlwI=";
        "3.3" = "sha256-/Yfgq6fkOuBUg3r9bNTbA6PyaT3rNhkIXm7Z2NlgStg=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://ftpmirror.gnu.org/gperf/";
    archive = "gperf-{version}.tar.gz";
    discovery = {

      url = "https://mirrors.kernel.org/gnu/gperf/";
      pattern = "gperf-[0-9]+(\\.[0-9]+)*\\.tar\\.(gz|bz2|xz|lz)";
      normalise =
        file:
        let
          matched = builtins.match "gperf-([0-9]+(\\.[0-9]+)*)\\.tar\\.(gz|bz2|xz|lz)" file;
        in
        if matched == null then null else builtins.head matched;
      include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
    };
  };
  tests = import ./tests/installed.nix;
  testDeps = {
    sentinel = tvp.lib.tests.fixtures.sentinel;
    alternateSource = tvp.lib.tests.fixtures.alternateSource;
  };
}
