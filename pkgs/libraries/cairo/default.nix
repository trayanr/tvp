{ tvp, ... }:
tvp.lib.package {
  pname = "cairo";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        inherit (tvp.packages)
          fontconfig
          freetype
          glib
          libpng
          libx11
          libxcb
          libxext
          libxrender
          meson
          pixman
          ;
        zlib = tvp.packages.zlib_1;
      };
      releases."1.18.6" = "sha256-HHZzCBdDN6dGlNoPPsBpwnFFIWOh70VAlkxQwwHxV9Q=";
    }
  ];

  source = tvp.lib.sources.archive {
    url = version: "https://cairographics.org/releases/cairo-${version}.tar.xz";
    discovery = {
      type = "git-tags";
      url = "https://gitlab.freedesktop.org/cairo/cairo.git";
      include = version: builtins.match "[0-9]+([.][0-9]+)+" version != null;
    };
  };
  tests = import ./tests.nix;
}
