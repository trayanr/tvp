{ pkgs, tvp }:
let
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        deps = {
          meson = tvp.packages.meson;
          ninja = tvp.packages.ninja;
          gperf = tvp.packages.gperf;
          pkg-config = tvp.packages.pkg-config;
          freetype = tvp.packages.freetype_2;
          expat = tvp.packages.expat_2;
        };
      };
      releases."2.18.3" = "sha256-T3tVSjjN94wDP2ZsiHHzdJ4UoJT2Wgf2MMke0LQ9NeM=";
    }
  ];
  pname = "fontconfig";
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url =
        version:
        "https://gitlab.freedesktop.org/api/v4/projects/890/packages/generic/fontconfig/${version}/fontconfig-${version}.tar.xz";
      discovery = {
        type = "git-tags";
        url = "https://gitlab.freedesktop.org/fontconfig/fontconfig.git";
        normalise =
          tag:
          let
            numeric = builtins.match "[0-9]+(\\.[0-9]+)+" tag;
            legacy = builtins.match "(fcpackage_|fc-|v)([0-9]+(_[0-9]+)+)" tag;
          in
          if numeric != null then
            tag
          else if legacy != null then
            pkgs.lib.replaceStrings [ "_" ] [ "." ] (builtins.elemAt legacy 1)
          else
            null;
      };
    };
    tests = import ./tests/owned.nix;

  };
  profileFamily = tvp.lib.packages.mkFamily {
    inherit pname;
    versionTable = tvp.lib.packages.mkTable [
      {
        def = {
          builder = ./public-build-steps.nix;
          deps = {
            meson = tvp.packages.meson;
            ninja = tvp.packages.ninja;
            gperf = tvp.packages.gperf;
            pkg-config = tvp.packages.pkg-config;
            freetype = tvp.packages.freetype_2;
            expat = tvp.packages.expat_2;
          };
        };
        releases."2.18.3" = "sha256-T3tVSjjN94wDP2ZsiHHzdJ4UoJT2Wgf2MMke0LQ9NeM=";
      }
    ];
    source = family.source;
    testDeps.python = tvp.packages.python_3;
    # Closure expectations are an independent consumer of the effective output.
    tests =
      {
        package,
        lib,
        context,
      }:
      (import ./tests/owned.nix { inherit package lib context; })
      // {
        upstream = import ./tests/profile-upstream.nix { inherit package lib context; };
        runtime-expectation = import ../../../lib/runtime-expectation.nix { inherit lib; } {
          inherit package;
          inherit context;
          python = package.tvp.declaredTestDependencies.python;
        };
      };
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.fontconfig = family;
  inherit canonical;
  inherit (family) instantiate;
  variants.build-steps = pkgs.lib.optionalAttrs (pkgs.stdenv.hostPlatform.system == "x86_64-linux") {
    fontconfig_2_18_3 = tvp.lib.packages.tagSelection {
      namespace = "packages.fontconfig_2_18_3.variants";
      selector = "build-steps";
      kind = "variant";
      pname = "fontconfig";
      version = "2.18.3";
      canonical = "fontconfig_2_18_3";
    } ((tvp.lib.packages.mkVersions (profileFamily // { variant = "build-steps"; })).fontconfig_2_18_3);
  };
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
