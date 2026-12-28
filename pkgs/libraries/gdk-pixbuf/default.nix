{ pkgs, tvp, ... }:
tvp.lib.package {
  pname = "gdk-pixbuf";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        inherit (tvp.packages)
          glib
          libpng
          libtiff
          meson
          ;
        jpeg = tvp.packages.libjpeg-turbo;
      };
      releases."2.44.8" = "sha256-kZ9SlRKWGhLoHNS0tGakjDkzRp5/mjEMZRPNT7JSujw=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://download.gnome.org/sources/gdk-pixbuf/${pkgs.lib.versions.majorMinor version}/gdk-pixbuf-${version}.tar.xz";
    discovery = {
      type = "git-tags";
      url = "https://gitlab.gnome.org/GNOME/gdk-pixbuf.git";
      include = version: builtins.match "[0-9]+([.][0-9]+)+" version != null;
    };
  };
  tests = import ./tests.nix;
}
