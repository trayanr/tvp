{ pkgs, tvp }:
let
  fontconfig = tvp.lib.package {
    pname = "fontconfig";

    versions = [
      {
        builder = ./build.nix;
        deps = {
          meson = tvp.packages.meson;
          ninja = tvp.packages.ninja;
          gperf = tvp.packages.gperf;
          pkg-config = tvp.packages.pkg-config;
          freetype = tvp.packages.freetype_2;
          expat = tvp.packages.expat_2;
        };
        releases."2.18.3" = "sha256-T3tVSjjN94wDP2ZsiHHzdJ4UoJT2Wgf2MMke0LQ9NeM=";
      }
    ];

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
  buildSteps = tvp.lib.package {
    pname = "fontconfig";
    profiles.build-steps.versions."2.18.3" = { };
    versions = [
      {
        builder = ./public-build-steps.nix;
        deps = {
          meson = tvp.packages.meson;
          ninja = tvp.packages.ninja;
          gperf = tvp.packages.gperf;
          pkg-config = tvp.packages.pkg-config;
          freetype = tvp.packages.freetype_2;
          expat = tvp.packages.expat_2;
        };
        releases."2.18.3" = "sha256-T3tVSjjN94wDP2ZsiHHzdJ4UoJT2Wgf2MMke0LQ9NeM=";
      }
    ];
    source = fontconfig.recipes.fontconfig.source;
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
in
fontconfig
// {
  variants.build-steps = pkgs.lib.optionalAttrs (
    pkgs.stdenv.hostPlatform.system == "x86_64-linux"
  ) buildSteps.variants.build-steps;
}
