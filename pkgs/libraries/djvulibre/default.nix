{ tvp, ... }:
tvp.lib.package {
  pname = "djvulibre";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        jpeg = tvp.packages.libjpeg-turbo;
        tiff = tvp.packages.libtiff;
      };
      releases."3.5.30" = "sha256-7l5FfUz+vlZvlLmeXj08x/XHndt0HCrCui5FbwAylkQ=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://downloads.sourceforge.net/project/djvu/DjVuLibre/${version}/djvulibre-${version}.tar.gz";
    discovery = {
      type = "directory-index";
      url = "https://djvu.sourceforge.net/";
      pattern = ''href="[^"]*djvulibre-[0-9][0-9.]*[.]tar[.]gz"'';
      normalise =
        raw:
        let
          match = builtins.match ''href="[^"]*djvulibre-([0-9]+([.][0-9]+)+)[.]tar[.]gz"'' raw;
        in
        if match == null then null else builtins.head match;
      scope = "Current stable source release linked by the official homepage; historical releases are not enumerated.";
    };
  };
  tests = import ./tests;
}
