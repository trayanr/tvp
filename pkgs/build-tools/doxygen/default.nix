{ pkgs, tvp }:
tvp.lib.package {
  pname = "doxygen";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        inherit (tvp.packages) bison;
        flex = tvp.lib.packages.withConstraint {
          reason = "Flex 2.7.3 generates incompatible yyscan_t types for Doxygen 1.18.0's reentrant scanners (westes/flex#895).";
        } tvp.packages.flex_2_6_4;
        python = tvp.packages.python-build_3;
      };
      releases."1.18.0" = "sha256-od7tcKZ4W77JWisqnkGdx/eyI6nXSoZErmEcji3N01Q=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/doxygen/doxygen/releases/download/Release_${
        builtins.replaceStrings [ "." ] [ "_" ] version
      }/doxygen-${version}.src.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/doxygen/doxygen";
      normalise =
        tag:
        if builtins.match "Release_[0-9]+_[0-9]+_[0-9]+" tag == null then
          null
        else
          builtins.replaceStrings [ "_" ] [ "." ] (pkgs.lib.removePrefix "Release_" tag);
    };
  };
  tests = import ./tests.nix;
}
