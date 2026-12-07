{ tvp, ... }:
let
  pname = "microhs-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        deps.hugs = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "The source MicroHs 0.17 bootstrap is qualified with the patched Sep2006 Hugs interpreter and its declared pattern-guard/control-stack profile, not an arbitrary future compiler generation.";
        } tvp.packages.hugs-bootstrap_2006_09;
      };
      releases."0.17.0.0" = "sha256-aTMhdcYy+5j5nx/XV/wkIaZWxPMP38LoKYa7TY3mWek=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://codeload.github.com/augustss/MicroHs/tar.gz/refs/tags/v${version}";
    };
    tests = import ./tests/default.nix;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
