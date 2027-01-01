# Internal opt-in recipe call. Retain arguments/edits outside mkDerivation and
# re-enter the same decoration for both customization routes and projections.
{
  lib,
  owned ? false,
}:
{
  recipe,
  args,
  dependencyNames,
  metadata,
  selection,
  mkTests,
  infrastructure ? { },
  passthru ? { },
  testContext ? null,
  argumentDefaults ? null,
}:
let
  steps = import ./build-steps.nix;
  toolProviders = import ./tool-providers.nix;
  build = import (if owned then ./owned-build.nix else ./native-build.nix) { inherit lib; };
  declared = recipe.__functionArgs or (builtins.functionArgs recipe);
  resolveArguments =
    current: specification:
    if argumentDefaults == null then
      current
    else
      builtins.intersectAttrs declared (argumentDefaults {
        arguments = current;
        inherit specification;
      })
      // current;

  # A build feature is editable only if the recipe wires it into the build.
  # Derived facts may still change through the inputs they describe.
  validateFeatures =
    original: specification:
    let
      editable = original.editableFeatures or [ ];
      before = original.buildFeatures or { };
      after = specification.buildFeatures or { };
      unsupported = builtins.filter (
        key:
        !(before ? ${key} && after ? ${key})
        || (!(builtins.elem key editable) && before.${key} != after.${key})
      ) (builtins.attrNames (before // after));
    in
    if editable != specification.editableFeatures or [ ] then
      throw "TVP: editableFeatures is declared by the recipe"
    else if unsupported != [ ] then
      throw "TVP: fixed or unknown buildFeatures: ${lib.concatStringsSep ", " unsupported}"
    else
      true;

  call =
    current: edits: customized:
    let
      unknown = lib.subtractLists (builtins.attrNames declared) (builtins.attrNames current);
      resolved = resolveArguments current specification;
      definition = recipe resolved;
      # The recipe reads the final result, so derived fields follow every edit.
      original = if builtins.isFunction definition then definition specification else definition;
      specification = builtins.foldl' (spec: edit: edit spec) original edits;
      published = builtins.attrNames original;

      overrideArguments =
        overrides:
        let
          changes = if builtins.isFunction overrides then overrides resolved else overrides;
        in
        if !(changes ? buildFeatures) then
          current // changes
        else
          let
            features = (original.buildFeatures or { }) // changes.buildFeatures;
          in
          assert validateFeatures original (original // { buildFeatures = features; });
          current // changes // { buildFeatures = (current.buildFeatures or { }) // changes.buildFeatures; };

      plan = specification.plan;
      package = build specification;
      # Edits change the effective providers as well as their build steps.
      # Older recipes may keep a dependency only in their arguments.
      # A runtime override may replace a default input without changing the
      # construction provider. Projections may target declared dependencies or
      # registered base tool roles. Only active tools enter dependencies; a
      # source-only test can remove steps without forcing their unused providers.
      dependencyProviders = specification.dependencyProviders or { };
      # Collect only active production providers; upstream plans may depend on A.
      usedTools =
        if !owned then
          { }
        else
          let
            parts = steps.partition plan;
            active = builtins.filter (step: step.enabled or true) (parts.first ++ parts.second);
          in
          toolProviders.collect (
            [
              (toolProviders.tag "bash" specification.bash)
              (toolProviders.tag "coreutils" specification.coreutils)
            ]
            ++ builtins.concatMap (step: step.tools or [ ]) active
          );
      dependencies =
        (lib.mapAttrs (name: provider: dependencyProviders.${name} or provider) usedTools)
        // (lib.mapAttrs
          (
            name: original:
            dependencyProviders.${name}
              or (if builtins.elem name published then specification.${name} or original else original)
          )
          (
            builtins.intersectAttrs (lib.genAttrs (
              if builtins.isFunction dependencyNames then dependencyNames specification else dependencyNames
            ) (_: null)) resolved
          )
        );
      provenance = metadata // {
        base = specification.base.name;
        baseConstruction = specification.base.construction or null;
        cc =
          if owned && specification.base ? compiler then
            specification.base.compiler
          else
            specification.base.stdenv.cc;
        deps = dependencies;
        declaredDependencies = dependencies;
        declaredInfrastructure = infrastructure;
        infra = builtins.attrNames infrastructure;
        customization = {
          inherit customized;
          edits = builtins.length edits;
        };
      };
      selected =
        selection
        // lib.optionalAttrs customized {
          kind = "override";
          operation = "recipe/spec";
        };
      finalMetadata = (package.tvp or { }) // provenance;
      finalTests = mkTests result;
      decorate =
        value:
        let
          reselect =
            changed:
            if owned && builtins.length package.outputs > 1 then changed.${value.outputName} else changed;
        in
        lib.optionalAttrs owned ((package.passthru or { }) // passthru)
        // value
        // lib.optionalAttrs owned (
          builtins.intersectAttrs {
            outputs = null;
            pname = null;
            version = null;
            src = null;
            stdenv = null;
            compiler = null;
            meta = null;
            runtime = null;
            development = null;
            buildEnvironment = null;
            artifact = null;
            buildStepRunner = null;
          } package
        )
        // {
          __tvpSelection = selected;
          tvp = finalMetadata;
          tests = finalTests;
          all = finalAll;
          override = overrides: reselect (call (overrideArguments overrides) edits true);
          edit = edit: reselect (call current (edits ++ [ edit ]) true);
          editSteps =
            edit: reselect (call current (edits ++ [ (spec: spec // { plan = edit spec.plan; }) ]) true);
          editRuntime =
            edit:
            reselect (
              call current (edits ++ [ (spec: spec // { runtime = edit (spec.runtime or { }); }) ]) true
            );
          specification = specification;
          buildSteps = plan;
        }
        // lib.optionalAttrs (testContext != null) {
          testContext = testContext result;
        }
        // lib.optionalAttrs (owned || specification ? passthru) {
          passthru =
            (package.passthru or { })
            // passthru
            // {
              tvp = finalMetadata;
              tests = finalTests;
            };
        };
      outputs = lib.genAttrs package.outputs (name: decorate package.${name} // outputs);
      finalAll = map (value: decorate value // outputs) package.all;
      result =
        decorate package
        // outputs
        // {
          all = finalAll;
        };
    in
    assert edits == [ ] || validateFeatures original specification;
    if unknown != [ ] then
      throw "TVP native recipe: unknown arguments: ${lib.concatStringsSep ", " unknown}"
    else if
      lib.subtractLists (
        (builtins.attrNames dependencies)
        ++ lib.optionals owned (builtins.attrNames (specification.base.tools or { }))
      ) (builtins.attrNames dependencyProviders) != [ ]
    then
      throw "TVP native recipe: dependency provider projection contains undeclared names"
    else if
      owned
      && builtins.length package.outputs > 1
      && lib.intersectLists package.outputs (builtins.attrNames passthru) != [ ]
    then
      throw "TVP named outputs: output name collides with catalogue passthru metadata"
    else
      result;
in
call args [ ] false
