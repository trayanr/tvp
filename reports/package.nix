# Select names from the release table before touching any package values.
# A file listing needs only the requested outputs, never the build/test graph.
{
  pkgs,
  recipes,
  canonical,
  packages,
  attrName,
}:
{
  name,
  byBuilder ? false,
  files ? false,
  steps ? false,
  step ? null,
  details ? true,
}:
let
  inherit (pkgs) lib;
  inherit (import ../lib/test-batch.nix { inherit lib; }) scopeOf;
  plain = builtins.unsafeDiscardStringContext;
  variant = builtins.match "([^.]+)[.]variants[.]([^.]+)" name;
  selected =
    if variant != null then
      packages.${builtins.head variant}.variants.${builtins.elemAt variant 1}
      or (throw "TVP: unknown variant '${name}'")
    else
      canonical.${name} or packages.${name} or (throw "TVP: unknown package '${name}'");
  family = recipes.${name} or (throw "TVP: --by-builder expects a package family, got '${name}'");
  releases = builtins.sort lib.versionOlder (builtins.attrNames family.versionTable);

  outputPaths = package: lib.genAttrs package.outputs (output: plain package.${output}.outPath);
  identity =
    consumer: package:
    let
      status = package.tvp.status or { level = "ok"; };
    in
    {
      inherit consumer status;
      inherit (package) pname version;
      builder = package.tvp.builder or null;
      definition = package.tvp.definition or null;
    }
    // lib.optionalAttrs (files || details) {
      outputs = if status.level == "broken" then { } else outputPaths package;
    };

  # Preserve store identities even for base tools without a public selector.
  provider = value: {
    name = value.name or null;
    version = value.version or null;
    selection = value.__tvpSelection or null;
    output = plain (toString value);
  };

  describe =
    consumer: package:
    let
      info = identity consumer package;
      entry = recipes.${package.pname}.versionTable.${package.version} or { };
      inventory = import ../lib/dependencies.nix {
        inherit pkgs;
        canonical.${consumer} = package;
        variants = { };
        construction.variants = { };
      };
    in
    info
    // {
      dependencies = inventory.edges;
    }
    // lib.optionalAttrs details {
      base = package.tvp.base or null;
      source = package.tvp.source or null;
      hash = entry.sha256 or null;
      patches = package.tvp.patches or [ ];
    }
    // lib.optionalAttrs ((!byBuilder || details) && info.status.level != "broken") {
      compiler = if (package.tvp.cc or null) != null then provider package.tvp.cc else null;
      runtime = map provider (package.runtime.libraries or [ ]);
      development = map provider (package.development.libraries or [ ]);
      tests = builtins.attrNames (package.tests or { });
      # Report the final values of explicitly configured options where the
      # builder publishes them. Keep builder defaults separate from user input.
      options = lib.mapAttrs (key: value: package.specification.${key} or value) (entry.def.opts or { });
      features = package.tvp.features or { };
    }
    // lib.optionalAttrs (details && info.status.level != "broken") {
      drv = plain package.drvPath;
      artifact = if package ? artifact then outputPaths package.artifact else null;
      steps = map (step: {
        inherit (step) name;
        enabled = step.enabled or true;
      }) (package.buildSteps or [ ]);
      buildFeatures = package.specification.buildFeatures or { };
      editableFeatures = package.specification.editableFeatures or [ ];
      testScopes = lib.mapAttrs scopeOf (package.tests or { });
      support = inventory.support;
    };

  release =
    version:
    let
      consumer = attrName family.pname version;
    in
    describe consumer canonical.${consumer};
in
if steps then
  (import ../lib/build-steps.nix).inspect step (
    selected.buildSteps or (throw "TVP: '${name}' does not expose a build plan")
  )
else if files then
  identity name selected
else if byBuilder then
  map release releases
else
  [ (describe name selected) ]
