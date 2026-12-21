{ pkgs, tvp }:
let
  pname = "shellcheck";
  project = "https://github.com/koalaman/shellcheck";
  discovery = {
    type = "git-tags";
    url = project;
    prefix = "v";
    include = version: builtins.match "[0-9]+[.][0-9]+[.][0-9]+" version != null;
  };
  binaryArchive =
    version: "${project}/releases/download/v${version}/shellcheck-v${version}.linux.x86_64.tar.xz";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        blob = {
          reason = "Use the official static ShellCheck release to validate TVP's shell wrappers without a Nixpkgs Haskell package.";
          needs = "A TVP GHC bootstrap, Cabal and pinned source dependencies for a source-built ShellCheck.";
          blocked.package = "shellcheck-from-source";
        };
      };
      releases."0.10.0" = "sha256-bIgasGmOTm6iNSRfIoMoYFRPF7o4ZEL+fp1in4y+34c=";
    }
    {
      def = {
        builder = ./build-0.12.0.nix;
        base = tvp.bases.gcc_9.full;
        source = tvp.lib.sources.archive {
          url =
            version: "https://hackage.haskell.org/package/ShellCheck-${version}/ShellCheck-${version}.tar.gz";
          inherit discovery;
        };
        opts.packagePlan = ./plan-0.12.0.json;
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "The offline Hackage plan is resolved against the bundled package database of TVP GHC 9.14.2.";
          } tvp.packages.ghc_9_14_2;
          # Preserve the upstream rendered man page from the official release.
          # The Linux archive only supplies this documentation file.
          manualArchive = import <nix/fetchurl.nix> {
            url = binaryArchive "0.12.0";
            sha256 = "sha256-KIJ5cNQWb1gykYKgWT9QbqVLQONPGEFP9DOSuv+dx1Q=";
          };
        };
      };
      releases."0.12.0" = "a82490087c5ab6b9992ad2db05c0966c92a7522e9f3493ff2e416904e44e30e9";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = binaryArchive;
      inherit discovery;
    };
    tests = import ./tests.nix;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  variants = tvp.lib.packages.mkVariants (
    family
    // {
      inherit pkgs;
      profiles.development = {
        base = family.versionTable."0.12.0".def.base;
        versions."0.12.0".opts.devMode = true;
      };
    }
  );
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
