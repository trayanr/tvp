# Register ordinary package families from literal release blocks.
{ lib, packages }:
{
  versions,
  aliasLines ? [ ],
  interface ? null,
  ...
}@args:
let
  versionTable = packages.mkReleaseTable versions;
  familyArgs = removeAttrs args [
    "versions"
    "aliasLines"
    "interface"
    "profiles"
  ];
  family = packages.mkFamily (familyArgs // { inherit versionTable; });

  # Bind helpers after selection so aliases retain their selector in reports.
  # Mapping values keeps name discovery lazy.
  expose = entries: if interface == null then entries else lib.mapAttrs (_: interface) entries;
  releases = packages.mkVersions family;
in
{
  recipes.${family.pname} = family;
  canonical = expose releases;
  inherit (family) instantiate;
  aliases = expose (
    packages.mkAliases {
      inherit (family) pname;
      inherit versionTable;
      canonical = releases;
      lines = aliasLines;
    }
  );
}
// lib.optionalAttrs (args ? profiles) {
  variants = lib.mapAttrs (_: expose) (packages.mkVariants (family // { inherit (args) profiles; }));
}
