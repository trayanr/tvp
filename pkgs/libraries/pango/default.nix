{ pkgs, tvp, ... }:
tvp.lib.package {
  pname = "pango";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        inherit (tvp.packages)
          cairo
          fontconfig
          freetype
          fribidi
          glib
          harfbuzz
          meson
          ;
      };
      releases."1.56.4" = "sha256-FwZeL8xfWlvb/8iEyVa/x8RRqW6MT7L4rYN8ZBPLWgE=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://download.gnome.org/sources/pango/${pkgs.lib.versions.majorMinor version}/pango-${version}.tar.xz";
    discovery = {
      type = "git-tags";
      url = "https://gitlab.gnome.org/GNOME/pango.git";
      include = version: builtins.match "[0-9]+([.][0-9]+)+" version != null;
    };
  };
  tests = import ./tests.nix;
}
