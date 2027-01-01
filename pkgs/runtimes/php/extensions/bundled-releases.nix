# Match the bundled source and SDK to the same PHP release.
{
  pkgs,
  tvp,
  minPHP,
  beforePHP ? null,
  builder,
  deps ? { },
  opts ? { },
  source ? null,
}:
let
  phpFamily = (import ../. { inherit pkgs tvp; }).recipes.php;
  releases = pkgs.lib.filterAttrs (
    version: _:
    pkgs.lib.versionAtLeast version minPHP
    && (beforePHP == null || pkgs.lib.versionOlder version beforePHP)
  ) phpFamily.versionTable;
in
{
  inherit (phpFamily) source;
  versions = pkgs.lib.mapAttrsToList (
    version: release:
    let
      libraries = if builtins.isFunction deps then deps release else deps;
    in
    {
      inherit builder;
      # A mixed family may give its standalone releases a different source.
      source = if source == null then phpFamily.source else source;
      deps = libraries // {
        php = tvp.lib.packages.withConstraint {
          reason = "Bundled modules use their PHP release's source and installed SDK.";
        } tvp.packages.${tvp.lib.versions.attrName "php" version};
      };
      opts = opts // {
        phpCompatibility.exact = version;
      };
      releases.${version} = release.sha256;
    }
  ) releases;
}
