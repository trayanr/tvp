{ tvp, ... }:
tvp.lib.package {
  pname = "gzip";

  versions = [
    {
      builder = ./build.nix;
      deps.pager = tvp.packages.less;
      opts.upstreamPagerShim = true;
      releases = {
        "1.13" = "sha256-dFTraTXbF8ZlVXbC4bD6vv04tNCTbg+H9IzQYs6RoFc=";
        "1.14" = "sha256-Aae4gb0iC/32Ffl7hxj4C9/T9q3ThbmT3Pbv0U6MCsY=";
      };
    }
    {
      builder = ./build.nix;
      deps.pager = tvp.packages.less;
      releases."1.15" = "sha256-mqDMeA3sFWuCgoRIM7NCq3ywjCXSzZoYac3Q3zHe/0g=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://mirrors.kernel.org/gnu/gzip/";
    archive = "gzip-{version}.tar.xz";
    discovery = {

      pattern = "gzip-[0-9][^\"]*\\.(tar(\\.(gz|xz))?|zip|shar)";
      normalise =
        file:
        let
          matched = builtins.match "gzip-([0-9]+(\\.[0-9]+)*)\\.(tar(\\.(gz|xz))?|zip|shar)" file;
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
