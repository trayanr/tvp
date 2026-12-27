# Register an ordinary family with the standard aliases.
{ lib, packages }:
{ versions, ... }@args:
let
  # mkTable keeps the block's release data separate from the builder inputs.
  toBlock =
    entry:
    {
      inherit (entry) releases;
      def = removeAttrs entry [
        "releases"
        "status"
      ];
    }
    // lib.optionalAttrs (entry ? status) { inherit (entry) status; };

  versionTable = packages.mkTable (map toBlock versions);
  family = packages.mkFamily (removeAttrs args [ "versions" ] // { inherit versionTable; });
  canonical = packages.mkVersions family;
in
{
  recipes.${family.pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = packages.mkAliases {
    inherit (family) pname;
    inherit versionTable canonical;
  };
}
