{ pkgs, tvp }:
let
  expat = tvp.lib.package {
    pname = "expat";

    versions = [
      {
        builder = ./build.nix;
        releases = {
          "2.9.0" = "sha256-HmNxhizDGZmzaMO4m0mZTwZ34bq18bK4WuN0H12AMFE=";
          "2.11.0" = "sha256-YedhS2AiAcKKGJ2v7nj1vOruGSu95GqTB1L/Cc9VQvo=";
        };
      }
    ];

    source = tvp.lib.sources.archive {
      url =
        version:
        "https://github.com/libexpat/libexpat/releases/download/R_${
          pkgs.lib.replaceStrings [ "." ] [ "_" ] version
        }/expat-${version}.tar.xz";
      discovery = {
        type = "git-tags";
        url = "https://github.com/libexpat/libexpat";
        normalise =
          tag:
          if builtins.match "R_[0-9]+(_[0-9]+)+" tag == null then
            null
          else
            builtins.replaceStrings [ "_" ] [ "." ] (builtins.substring 2 (builtins.stringLength tag) tag);
      };
    };
    tests = import ./tests;

    profiles =
      builtins.mapAttrs
        (_: opts: {
          versions = builtins.mapAttrs (_: _: { inherit opts; }) expat.recipes.expat.versionTable;
        })
        {
          static.buildFeatures.shared = false;
          utf16.characterType = "ushort";
          utf16-static = {
            characterType = "ushort";
            buildFeatures.shared = false;
          };
        };
  };
in
expat
