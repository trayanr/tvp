{ pkgs, tvp }:
tvp.lib.package {
  pname = "openjpeg";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        inherit (tvp.packages)
          libpng
          libtiff
          lcms2
          zlib
          ;
      };
      releases."2.5.4" = "sha256-ppX74ZwBZfKVqFMbHk6FXNlNCHXS+I7EthCAZ34nGIo=";
    }
  ];

  source = tvp.lib.sources.archive {
    url = version: "https://github.com/uclouvain/openjpeg/archive/refs/tags/v${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/uclouvain/openjpeg";
      normalise =
        tag:
        if builtins.match "v[0-9]+\\.[0-9]+\\.[0-9]+" tag == null then
          null
        else
          pkgs.lib.removePrefix "v" tag;
    };
  };
  tests = import ./tests.nix;
}
