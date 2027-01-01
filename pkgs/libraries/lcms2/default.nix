{ pkgs, tvp }:
tvp.lib.package {
  pname = "lcms2";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        jpeg = tvp.packages.libjpeg-turbo;
        inherit (tvp.packages) libtiff zlib;
      };
      releases."2.20" = "sha256-GP9VBPqcyKKx81kRgNkOrRbIoup45TBSO0bqtw4cprk=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/mm2/Little-CMS/releases/download/lcms${version}/lcms2-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/mm2/Little-CMS";
      normalise =
        tag:
        if builtins.match "lcms2(\\.[0-9]+)+" tag == null then null else pkgs.lib.removePrefix "lcms" tag;
    };
  };
  tests = import ./tests.nix;
}
