# Resolve only requested root definitions. Full-catalogue ownership inventories
# remain separate: looking up one package must not evaluate unrelated recipes.
{
  lib,
  canonical,
  variants,
  bases,
  construction,
  compositions,
  tools,
  checks,
  smokeBatches,
}:
labels:
let
  plain = builtins.unsafeDiscardStringContext;
  baseTree =
    field:
    lib.mapAttrs (name: base: if base.name == name then base.${field} or { } else { }) bases;
  namespace = scope: values: allOutputs: {
    inherit scope values allOutputs;
  };
  namespaces = {
    packages = namespace "canonical" canonical false;
    compositions = namespace "composition" compositions false;
    bases = namespace "bases" (lib.mapAttrs (_: base: base.stdenv) bases) false;
    components = namespace "bases" (baseTree "components") false;
    bootstrap = namespace "bases" (baseTree "bootstrap") false;
    consumers = namespace "bases" (baseTree "consumerPackages") false;
    bootstrapVariants = namespace "construction" construction.variants false;
    bootstrapBases = namespace "construction" (
      lib.mapAttrs (_: base: base.stdenv) construction.bases
    ) false;
    bootstrapComponents = namespace "construction" (
      lib.mapAttrs (_: base: base.components or { }) construction.bases
    ) false;
    bootstrapStages = namespace "construction" (
      lib.mapAttrs (_: base: base.bootstrap or { }) construction.bases
    ) false;
    bootstrapConsumers = namespace "construction" (
      lib.mapAttrs (_: base: base.consumerPackages or { }) construction.bases
    ) false;
    tools = namespace "tools" tools true;
    checks = namespace "checks" checks true;
    smoke = namespace "smoke" smokeBatches true;
  };
  scopes = [
    "canonical"
    "variants"
    "composition"
    "construction"
    "bases"
    "tools"
    "checks"
    "smoke"
  ];
  broken = value: builtins.isAttrs value && (value.tvp.status.level or "ok") == "broken";
  root =
    ns: value:
    {
      inherit (ns) scope;
      status = value.tvp.status or null;
      drv = if broken value then null else plain value.drvPath;
      outputs = if ns.allOutputs then value.outputs or [ "out" ] else [ (value.outputName or "out") ];
      evidence = "evaluated selected TVP recipe definition";
    };
  variantNamespace = namespace "variants" { } false;
  variantRoots = lib.concatMapAttrs (
    profile:
    lib.mapAttrs' (
      name: value:
      lib.nameValuePair "packages.${name}.variants.${profile}" (root variantNamespace value)
    )
  ) variants;
  walk =
    ns: prefix: value:
    if broken value || lib.isDerivation value then
      { ${prefix} = root ns value; }
    else if builtins.isAttrs value then
      lib.concatMapAttrs (name: child: walk ns "${prefix}.${name}" child) value
    else
      { };
  unknown = label: throw "Unknown dependency root label: ${label}; use --list-roots";
  select =
    label:
    if lib.hasPrefix "@" label then
      let
        scope = lib.removePrefix "@" label;
      in
      if !(builtins.elem scope scopes) then
        throw "Unknown dependency root group: ${label}"
      else if scope == "variants" then
        variantRoots
      else
        lib.concatMapAttrs (
          prefix: ns: if ns.scope == scope then walk ns prefix ns.values else { }
        ) namespaces
    else
      let
        parts = lib.splitString "." label;
        prefix = builtins.head parts;
        path = builtins.tail parts;
        variant = builtins.match "packages[.]([^.]+)[.]variants[.]([^.]+)" label;
        ns = if variant == null then namespaces.${prefix} or null else variantNamespace;
        value =
          if variant != null then
            variants.${builtins.elemAt variant 1}.${builtins.elemAt variant 0} or null
          else if ns != null && lib.hasAttrByPath path ns.values then
            lib.getAttrFromPath path ns.values
          else
            null;
      in
      if path == [ ] || value == null || !(broken value || lib.isDerivation value) then
        unknown label
      else
        { ${label} = root ns value; };
  selected = if labels == [ ] then [ "@canonical" ] else labels;
  roots = lib.foldl' (result: label: result // select label) { } selected;
in
assert builtins.isList labels && builtins.all builtins.isString labels;
{
  schema = 1;
  inherit roots;
  groups = builtins.listToAttrs (
    map (
      scope:
      lib.nameValuePair scope (
        builtins.attrNames (lib.filterAttrs (_: row: row.scope == scope && row.drv != null) roots)
      )
    ) scopes
  );
  defaultGroup = "canonical";
  # Classification is deliberately limited to selected definitions. A focused
  # build graph must not claim global provenance that it has not evaluated.
  registrationScope = "selected-roots";
  outputRegistrations = [ ];
  borrowed = [ ];
}
