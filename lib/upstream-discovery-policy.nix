# Catalogue admission only: querying live feeds remains the upstream command's job.
{ lib }:
rows:
let
  sources = import ./sources { inherit lib; };
  validFeed =
    upstream:
    upstream != null
    && (builtins.tryEval (
      builtins.deepSeq
        (sources.archive {
          url = "https://example.invalid/discovery-admission";
          discovery = upstream;
        }).discovery
        true
    )).success;
  nonblank = value: builtins.isString value && builtins.match "[[:space:]]*" value == null;
  inspect =
    row:
    let
      upstream = row.upstream or null;
      configured = validFeed upstream;
      reason = row.discoveryException or null;
    in
    {
      family = row.pname;
      inherit configured reason;
      valid = if configured then reason == null else upstream == null && nonblank reason;
    };
  inspected = map inspect rows;
  failed = builtins.filter (row: !row.valid) inspected;
in
assert rows != [ ] || throw "TVP: release discovery admission received an empty catalogue";
assert
  failed == [ ]
  || throw "TVP: families need release discovery or an explicit source.discoveryException: ${builtins.toJSON failed}";
{
  schema = "tvp.upstream-discovery-policy/v1";
  families = builtins.length rows;
  configured = builtins.length (builtins.filter (row: row.configured) inspected);
  exceptions = map (row: { inherit (row) family reason; }) (
    builtins.filter (row: !row.configured) inspected
  );
  scope = "Evaluated catalogue discovery declarations; live feed availability is checked by upstream, not package builds.";
}
