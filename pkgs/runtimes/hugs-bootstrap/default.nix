{ tvp, ... }:
let
  pname = "hugs-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        deps.bison = tvp.packages.bison_3;
        patches = [
          {
            file = ./patches/0002-hugs-pattern-guards.patch;
            reason = "Add Haskell pattern guards required by the source MicroHs bootstrap; regenerate the parser from the patched grammar with declared Bison.";
          }
          {
            file = ./patches/0003-hugs-bigger-control-stack.patch;
            reason = "Retain the documented MicroHs bootstrap interpreter capacity, confined to this construction profile; the later MicroHs build must also supply an adequate process stack.";
          }
        ];
      };
      releases."2006.09" = "sha256-qvrKnKVEVy6+9wu+hrXrCrql18EcC3ZtfbcqRrAivtU=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = _: "https://www.haskell.org/hugs/downloads/2006-09/hugs98-plus-Sep2006.tar.gz";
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
