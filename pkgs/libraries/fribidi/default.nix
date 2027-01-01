{ tvp, ... }:
tvp.lib.package {
  pname = "fribidi";

  versions = [
    {
      builder = ./build.nix;
      deps.meson = tvp.packages.meson;
      releases."1.0.16" = "sha256-GxzeWyNdQEeekb4vDoijCeMhTIq0cOyKJ0TYKlqeoFw=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/fribidi/fribidi/releases/download/v${version}/fribidi-${version}.tar.xz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/fribidi/fribidi";
      prefix = "v";
    };
  };
  tests = import ./tests.nix;
}
