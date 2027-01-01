# Lazy, context-free registrations for intended recipes, separate from selector intent.
{
  lib,
  graph,
  inventory,
  tools,
  checks,
  smokeBatches,
  registry,
  borrowed,
  borrowedSource,
}:
let
  plain = builtins.unsafeDiscardStringContext;
  consumerLabels =
    row:
    if row.ownerScope == "ordinary" then
      "packages.${row.consumer}"
    else if row.ownerScope == "public-variant" then
      "variants.${builtins.replaceStrings [ "/" ] [ "." ] row.consumer}"
    else if row.ownerScope == "construction" then
      "bootstrapVariants.${builtins.replaceStrings [ "/" ] [ "." ] row.consumer}"
    else
      "compositions.${row.consumer}";
  owners = builtins.listToAttrs (
    map (row: lib.nameValuePair (consumerLabels row) row) inventory.consumers
  );
  scopes = import ./dependency-scopes.nix;
  scope = name: scopes.${builtins.head (lib.splitString "." name)};
  roots =
    lib.mapAttrs' (
      name: value:
      let
        status = owners.${name}.status or null;
        broken = (status.level or "ok") == "broken";
        variant = builtins.match "variants[.]([^.]+)[.](.+)" name;
        label =
          if variant == null then
            name
          else
            "packages.${builtins.elemAt variant 1}.variants.${builtins.elemAt variant 0}";
      in
      lib.nameValuePair label {
        scope = scope name;
        inherit status;
        drv = if broken then null else value.drv;
        outputs = value.outputs;
        evidence = "evaluated TVP graph registration";
      }
    ) graph.entries
    // lib.mapAttrs' (
      name: value:
      lib.nameValuePair "tools.${name}" {
        scope = scopes.tools;
        status = null;
        drv = plain value.drvPath;
        outputs = value.outputs or [ "out" ];
        evidence = "evaluated TVP CLI definition";
      }
    ) tools
    // lib.mapAttrs' (
      name: value:
      lib.nameValuePair "checks.${name}" {
        scope = scopes.checks;
        status = null;
        drv = plain value.drvPath;
        outputs = value.outputs or [ "out" ];
        evidence = "evaluated repository check definition";
      }
    ) checks
    // lib.mapAttrs' (
      name: value:
      lib.nameValuePair "smoke.${name}" {
        scope = scopes.smoke;
        status = null;
        drv = plain value.drvPath;
        outputs = value.outputs or [ "out" ];
        evidence = "evaluated standard smoke suite";
      }
    ) smokeBatches;
  taggedBorrowed = lib.filter (
    edge: (edge.selection.kind or null) == "foreign" && (edge.resolved.drv or null) != null
  ) inventory.edges;
in
{
  schema = 1;
  inherit roots;
  groups = builtins.listToAttrs (
    map (
      s:
      lib.nameValuePair s (
        builtins.attrNames (lib.filterAttrs (_: r: r.scope == s && r.drv != null) roots)
      )
    ) (lib.unique (builtins.attrValues scopes))
  );
  defaultGroup = "canonical";
  outputRegistrations = registry;
  borrowed =
    lib.mapAttrsToList (attribute: p: {
      drv = plain p.drvPath;
      inherit attribute;
      source = plain borrowedSource;
      evidence = "explicit attribute from pinned nixpkgs input";
    }) borrowed
    ++ lib.unique (
      map (edge: {
        drv = edge.resolved.drv;
        attribute = edge.dependency;
        source = null;
        evidence = "evaluated dependency explicitly marked foreign";
      }) taggedBorrowed
    );
}
