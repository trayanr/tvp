{
  lib,
  versions,
  tests,
  familyContext ? null,
}:
rec {
  # New ordinary authoring; retained construction keeps the low-level API.
  mkFamily = import ./family.nix {
    inherit lib;
    defaultContext = familyContext;
    api = {
      inherit
        mkDefs
        mkTable
        mkVersions
        mkAliases
        ;
    };
  };

  # Evaluation-only evidence of the expression selected by a definition. Never
  # feed this tag to a builder or use a realised version to guess its intent.
  # Reapply it to output projections; explicit overrides are choices of their
  # own, rather than misleading evidence that an unmodified alias was used.
  tagSelection =
    selection: package:
    let
      changed =
        operation: value:
        tagSelection (
          selection
          // {
            kind = "override";
            inherit operation;
          }
        ) value;
      decorate =
        value:
        value
        // {
          __tvpSelection = selection;
        }
        // lib.optionalAttrs (package ? all && builtins.isList package.all) {
          all = projectedAll;
        }
        // lib.optionalAttrs (value ? override) {
          override = lib.mirrorFunctionArgs value.override (args: changed "override" (value.override args));
        }
        // lib.optionalAttrs (value ? overrideAttrs) {
          overrideAttrs = lib.mirrorFunctionArgs value.overrideAttrs (
            args: changed "overrideAttrs" (value.overrideAttrs args)
          );
        }
        // lib.genAttrs (lib.filter (name: value ? ${name}) [
          "edit"
          "editSteps"
          "editRuntime"
        ]) (name: edit: changed name (value.${name} edit));
      projectedAll = map (value: decorate value // projectedOutputs) (package.all or [ ]);
      projectedOutputs = lib.genAttrs (package.outputs or [ ]) (
        output: decorate package.${output} // projectedOutputs
      );
    in
    decorate package // projectedOutputs;

  # A constraint belongs at the dependency choice, outside derivation inputs.
  withConstraint =
    constraint: package:
    tagSelection (
      (package.__tvpSelection or {
        kind = "unknown";
      }
      )
      // constraint
    ) package;

  # What TVP claims about a version, as a fact rather than a comment.
  #
  #   ok        built the way upstream builds it
  #   degraded  builds, but a documented capability is off or a known defect bites
  #   broken    does not build here
  #
  # Anything other than `ok` must say what is wrong and what would fix it, so a
  # status can never decay into an unexplained label nobody dares remove.
  # Evaluation-only: it reaches `passthru`, which `mkDerivation` strips before
  # hashing.
  #
  # Deliberately not `meta.broken`. That makes Nix refuse to *evaluate* the
  # attribute, which breaks `nix flake check` and hides the version from the
  # catalogue — the opposite of what a preservation project wants. A broken
  # version stays addressable and stays listed; the status is the record.
  statusLevels = [
    "ok"
    "degraded"
    "broken"
  ];

  # Compatibility for named definition maps. Ordinary inline definitions receive
  # their first-release label from mkTable, without repeating a version here.
  mkDefs = lib.mapAttrs (name: def: def // { inherit name; });

  checkDeps =
    attr: deps:
    let
      bad = lib.attrNames (lib.filterAttrs (_: v: !(lib.isDerivation v)) deps);
    in
    if bad == [ ] then
      deps
    else
      throw "TVP: ${attr} has non-derivation values in `deps`: ${lib.concatStringsSep ", " bad}. Build options belong in `opts`.";

  # Releases grouped under the definition they use. A list, not an attrset, so
  # blocks stay in release order and a definition may appear in more than one —
  # openssl 0.9 returns to its first recipe after the hardened run.
  #
  # A release is its hash, or an attrset where there is more than a hash to
  # state. Nix rejects a duplicate within one block; this catches one across
  # blocks, which it cannot see.
  #
  # A status belongs to the block when the recipe causes it — every ruby 4.0 is
  # degraded for the same reason — and to the release when the release does, as
  # openssl 3.0.4 is alone in its 64. Both at once is a contradiction, not a
  # merge.
  mkTable =
    blocks:
    let
      entries = lib.concatMap (
        block:
        let
          definition =
            if block.def ? name then
              block.def
            else
              {
                deps = { };
              }
              // block.def
              // {
                name = builtins.head (
                  builtins.sort (a: b: builtins.compareVersions a b < 0) (builtins.attrNames block.releases)
                );
              };
        in
        lib.mapAttrsToList (
          version: raw:
          let
            release = if lib.isString raw then { sha256 = raw; } else raw;
          in
          if !(block ? def) then
            throw "TVP: the block holding ${version} names no definition."
          else if block ? status && release ? status then
            throw "TVP: ${version} declares a status and so does its block. One of them is wrong."
          else
            lib.nameValuePair version (
              {
                def = definition;
              }
              // lib.optionalAttrs (block ? status) { inherit (block) status; }
              // release
            )
        ) block.releases
      ) blocks;

      byName = builtins.groupBy (entry: entry.name) entries;
      dupes = builtins.attrNames (lib.filterAttrs (_: group: builtins.length group > 1) byName);
    in
    if dupes == [ ] then
      lib.listToAttrs entries
    else
      throw "TVP: versions in more than one block: ${lib.concatStringsSep ", " dupes}";

  # A version names a definition and adds only what varies per release. Naming
  # one forbids overriding it: a version whose recipe differs forks a definition.
  entryFields = [
    "def"
    "sha256"
    "status"
  ];

  checkEntry =
    attr: entry:
    let
      extra = lib.subtractLists entryFields (lib.attrNames entry);
    in
    if !(entry ? def) || extra == [ ] then
      entry
    else
      throw "TVP: ${attr} sets ${lib.concatStringsSep ", " extra} alongside `def`. A version that differs forks its definition rather than overriding it.";

  # Source TVP changed, and why. A patch is version data: it belongs to the
  # definition that needs it and never forks a builder, which only holds
  # procedure. The builder receives bare paths; the reasons reach the catalogue.
  checkPatches =
    attr: patches:
    let
      bad = lib.filter (p: !(p ? file && p ? reason)) patches;
    in
    if bad == [ ] then
      patches
    else
      throw "TVP: ${attr} has patches missing `file` or `reason`. A patch states what it changes and why.";

  # A package that installs an upstream binary rather than building from source.
  # `needs` states what would replace it.
  checkBlob =
    attr: blob:
    if !(blob ? reason && blob ? needs) then
      throw "TVP: ${attr} declares `blob` and must state both `reason` and `needs`"
    else
      blob;

  # The low-level interface validates resolved definitions. mkFamily supplies its
  # selected base before reaching this layer; retained callers declare it directly.
  # `null` records the historical no-base constructor boundary.
  checkDef =
    attr: entry:
    if !(entry ? def) then
      throw "TVP: ${attr} has no `def`. Declare `def` in the release block passed to tvp.lib.packages.mkTable."
    else if !(entry.def ? base) then
      throw "TVP: the definition behind ${attr} declares no `base`. Ordinary definitions receive a base from their family context; compatibility definitions must declare their base explicitly."
    else
      entry.def;

  # What a blocked version is waiting for, as something groupable. `needs` says
  # it in prose; this is the same claim in a form the status report can count.
  blockedKinds = [
    "base"
    "package"
    "platform"
  ];

  checkStatus =
    attr: status:
    if !(lib.elem status.level statusLevels) then
      throw "TVP: ${attr} has status level '${status.level}'; expected one of ${lib.concatStringsSep ", " statusLevels}"
    else if status.level != "ok" && !(status ? reason && status ? needs) then
      throw "TVP: ${attr} is '${status.level}' and must declare both `reason` and `needs`"
    else if
      status.level == "degraded" && !(status ? capability) && (status.knownTestFailures or [ ]) == [ ]
    then
      throw "TVP: ${attr} is degraded but anchors the claim to nothing. Name the `capability` that is off, or the `knownTestFailures` the defect causes."
    else if (status.knownTestFailures or [ ]) != [ ] && status.level == "ok" then
      throw "TVP: ${attr} declares knownTestFailures but claims level 'ok'"
    else if
      (status.blocked or { }) != { }
      && !(builtins.all (k: lib.elem k blockedKinds) (builtins.attrNames status.blocked))
    then
      throw "TVP: ${attr} is blocked on an unknown kind. Use one of ${lib.concatStringsSep ", " blockedKinds}."
    else
      status;

  # `packageMeta` describes the package rather than a version — one upstream
  # index serves all nine Rubies. It is written once in the package's
  # default.nix and copied onto each version's passthru, because the package set
  # is flat and versions are the only things with a name in it.
  mkVersions =
    {
      # What this package still borrows from nixpkgs. Anything a builder declares
      # that is neither here nor in the version table fails to evaluate.
      infra,
      pname,
      versionTable,
      extraArgs ? { },
      packageMeta ? { },
      testDeps ? { },
      # A family resolves sources; recipes receive the selected source directly.
      source ? null,
      variant ? null,
      rebindTests ? null,
      argumentDefaults ? null,
      # Origin metadata exported by mkFamily; never a production input.
      authoring ? null,
      # Method exported by mkFamily; it is not a build input.
      instantiate ? null,
    }:
    lib.mapAttrs' (
      version: rawEntry:
      let
        attr = versions.attrName pname version;
        entry = checkEntry attr rawEntry;
        recipe = checkDef attr entry;

        definition =
          recipe.name
            or (throw "TVP: the definition behind ${attr} carries no name. Build the version table with tvp.lib.packages.mkTable; named compatibility maps can use mkDefs.");

        status = checkStatus attr (entry.status or { level = "ok"; });
        patches = checkPatches attr (recipe.patches or [ ]);
        inherit (recipe) base;

        selectedSource = recipe.source or source;
        sourceDescriptor = builtins.isAttrs selectedSource && (selectedSource.__tvpSource or false);
        # Exact upstream release tags are metadata, resolved independently of build inputs.
        packageMetadata =
          packageMeta
          // lib.optionalAttrs (packageMeta ? security && builtins.isFunction packageMeta.security) {
            security = packageMeta.security { inherit version; };
          };
        sourceMetadata =
          assert
            !(sourceDescriptor && selectedSource.discovery != null && packageMeta ? upstream)
            || throw "TVP: ${attr} declares discovery in both its source and packageMeta.upstream";
          packageMetadata
          // lib.optionalAttrs sourceDescriptor {
            source = selectedSource.describe {
              inherit version;
              inherit (entry) sha256;
            };
          }
          // lib.optionalAttrs (sourceDescriptor && selectedSource.discovery != null) {
            upstream = selectedSource.discovery;
          }
          // lib.optionalAttrs (sourceDescriptor && (selectedSource.discoveryException or null) != null) {
            upstreamDiscoveryException = selectedSource.discoveryException;
          };

        builder = import recipe.builder;
        currentExtraArgs =
          extraArgs
          //
            lib.optionalAttrs
              (
                rebindTests != null
                && !(recipe ? testContext)
                && extraArgs ? mkTests
                && extraArgs.mkTests ? override
              )
              {
                mkTests = rebindTests extraArgs.mkTests;
              };

        pkg = lib.makeOverridable builder (
          builtins.intersectAttrs (builtins.functionArgs builder) infra
          // {
            inherit version;
            inherit (entry) sha256;
          }
          # Compatibility constructor only: ordinary family builders receive
          # their effective owned base through argumentDefaults above.
          // lib.optionalAttrs (base != null) { inherit (base) stdenv; }
          // checkDeps attr recipe.deps
          // lib.optionalAttrs (patches != [ ]) { patches = map (p: p.file) patches; }
          // (recipe.opts or { })
          // currentExtraArgs
        );
        selection = {
          namespace = if variant == null then "canonical" else "packages.${attr}.variants";
          selector = if variant == null then attr else variant;
          kind = if variant == null then "exact" else "variant";
          inherit pname version;
          canonical = attr;
        };
        owned = recipe ? constructor;
        ownedPackage = recipe.constructor (
          {
            recipe = builder;
            args =
              builtins.intersectAttrs (builtins.functionArgs builder) infra
              // (recipe.helpers or { })
              // {
                inherit base version;
                src =
                  if selectedSource == null then
                    throw "TVP: owned definition ${attr} requires a family source factory."
                  else
                    selectedSource {
                      inherit version;
                      inherit (entry) sha256;
                    };
              }
              // checkDeps attr recipe.deps
              // lib.optionalAttrs (patches != [ ]) { patches = map (p: p.file) patches; }
              // (recipe.opts or { })
              // removeAttrs currentExtraArgs [ "mkTests" ];
            dependencyNames = recipe.dependencyNames or (lib.attrNames (checkDeps attr recipe.deps));
            infrastructure = infra;
            inherit selection;
            testContext = recipe.testContext or null;
            metadata =
              sourceMetadata
              // {
                inherit status definition;
                builder = baseNameOf recipe.builder;
                declaredTestDependencies = checkDeps "${attr} tests" testDeps;
                dependencyReasons = recipe.dependencyReasons or { };
              }
              // lib.optionalAttrs (variant != null) {
                canonical = false;
                inherit variant;
              }
              // lib.optionalAttrs (patches != [ ]) {
                patches = map (p: {
                  inherit (p) reason;
                  file = baseNameOf p.file;
                }) patches;
              }
              // lib.optionalAttrs (recipe ? blob) { blob = checkBlob attr recipe.blob; };
            mkTests =
              package:
              removeAttrs ((currentExtraArgs.mkTests or (_: { })) package) (status.knownTestFailures or [ ]);
            passthru = lib.optionalAttrs (currentExtraArgs ? mkTests && currentExtraArgs.mkTests ? override) {
              inherit (currentExtraArgs) mkTests;
            };
          }
          // lib.optionalAttrs (argumentDefaults != null) { inherit argumentDefaults; }
        );
      in
      lib.nameValuePair attr (
        if owned then
          tagSelection selection ownedPackage
        else
          tagSelection
            {
              namespace = "canonical";
              selector = attr;
              kind = "exact";
              inherit pname version;
              canonical = attr;
            }
            (
              pkg.overrideAttrs (old: {
                passthru =
                  old.passthru
                  // {
                    tvp =
                      (old.passthru.tvp or { })
                      // sourceMetadata
                      // {
                        inherit status;
                        # The name, not the record: passthru is read by tooling, and a
                        # whole stdenv in it makes `nix eval` unusable.
                        base = if base == null then null else base.name;
                        # The filename, so `builder-names` can compare it against the lowest
                        # version that reaches it. A path here would print a store path.
                        builder = baseNameOf recipe.builder;
                        inherit definition;
                        # Names only, for the same reason.
                        infra = lib.attrNames infra;
                        declaredInfrastructure = infra;
                        # Generic declared edges include build/test tools even when a
                        # particular builder does not put them in its own tvp.deps.
                        declaredDependencies = checkDeps attr recipe.deps;
                        declaredTestDependencies = checkDeps "${attr} tests" testDeps;
                        dependencyReasons = recipe.dependencyReasons or { };
                      }
                      // lib.optionalAttrs (patches != [ ]) {
                        patches = map (p: {
                          inherit (p) reason;
                          file = baseNameOf p.file;
                        }) patches;
                      }
                      // lib.optionalAttrs (recipe ? blob) { blob = checkBlob attr recipe.blob; };

                    # A test a release is known to fail is dropped from the suite, never
                    # silently, and only where the status says which and why. Keeping it
                    # would make CI red forever and train everyone to ignore it; deleting
                    # the test would hide the defect from every other version.
                    tests = removeAttrs (old.passthru.tests or { }) (status.knownTestFailures or [ ]);
                  }
                  // lib.optionalAttrs (currentExtraArgs ? mkTests && currentExtraArgs.mkTests ? override) {
                    # Packages opt into rebinding their test environment locally. Keep
                    # the factory outside tvp metadata, which catalogue tools serialize.
                    inherit (currentExtraArgs) mkTests;
                  };
              })
            )
      )
    ) versionTable;

  # `//` would resolve a duplicate silently in favour of the last set. Names
  # only: forcing a package here recurses, since bundler pins a TVP Ruby.
  merge =
    sets:
    let
      owners = builtins.groupBy (entry: entry.name) (
        lib.concatMap (source: map (name: { inherit name source; }) (lib.attrNames sets.${source})) (
          lib.attrNames sets
        )
      );

      clashes = lib.filterAttrs (_: srcs: lib.length srcs > 1) owners;
    in
    if clashes == { } then
      lib.foldl' (a: b: a // b) { } (lib.attrValues sets)
    else
      throw "TVP: package names defined more than once: ${
        lib.concatStringsSep ", " (
          lib.mapAttrsToList (
            attr: entries: "${attr} (${lib.concatMapStringsSep " + " (entry: entry.source) entries})"
          ) clashes
        )
      }";

  # Package-local named builds reuse version data without forcing a canonical
  # derivation first. This also permits bootstrap builds whose canonical
  # counterpart depends on the base they help construct.
  mkVariants =
    { pkgs, profiles, ... }@args:
    lib.mapAttrs (
      profileName: profile:
      let
        extraArgs = args.extraArgs or { };
        variantPackages = mkVersions (
          removeAttrs args [
            "pkgs"
            "profiles"
            "constructionRecipe"
          ]
          // {
            versionTable = lib.mapAttrs (
              version: overrides:
              let
                entry = args.versionTable.${version};
                extra = lib.subtractLists [
                  "deps"
                  "opts"
                ] (lib.attrNames overrides);
              in
              if extra != [ ] then
                throw "TVP: variant ${profileName}/${args.pname}/${version} has unsupported fields: ${lib.concatStringsSep ", " extra}"
              else
                entry
                // {
                  def = entry.def // {
                    base = profile.base;
                    deps = entry.def.deps // (overrides.deps or { });
                    opts = (entry.def.opts or { }) // (overrides.opts or { });
                  };
                }
            ) profile.versions;
            variant = profileName;
            inherit extraArgs;
            rebindTests =
              factory:
              factory.override {
                pkgs = tests.compatibility.withBase {
                  inherit pkgs;
                  base = profile.base;
                };
              };
          }
        );
      in
      lib.mapAttrs (
        name: package:
        tagSelection
          {
            namespace = "packages.${name}.variants";
            selector = profileName;
            kind = "variant";
            pname = args.pname;
            version = package.version;
            canonical = versions.attrName args.pname package.version;
          }
          (
            if args.versionTable.${package.version}.def ? constructor then
              package
            else
              package.overrideAttrs (old: {
                passthru = old.passthru // {
                  tvp = old.passthru.tvp // {
                    canonical = false;
                    variant = profileName;
                  };
                };
              })
          )
      ) variantPackages
    ) profiles;

  mergeVariants =
    sets:
    let
      names = lib.unique (lib.concatMap lib.attrNames (lib.attrValues sets));
    in
    lib.genAttrs names (profile: merge (lib.mapAttrs (_: profiles: profiles.${profile} or { }) sets));

  mergeNamespaces = sets: {
    # Follow the existing registration tree, without inspecting source tokens or
    # forcing package producers. A leaf is one registered family entrypoint.
    familyEntrypoints = lib.concatLists (
      lib.mapAttrsToList (
        namespace: entry:
        if entry ? familyEntrypoints then
          map (family: family // { namespaces = [ namespace ] ++ family.namespaces; }) entry.familyEntrypoints
        else
          [
            {
              namespaces = [ namespace ];
              recipes = lib.mapAttrs (_: recipe: {
                origin = recipe.authoring or null;
                versionOrigins = lib.mapAttrs (_: release: release.def.authoring or null) recipe.versionTable;
                retainedConstructionRecipe = recipe ? constructionRecipe;
              }) (entry.recipes or { });
            }
          ]
      ) sets
    );
    recipes = merge (lib.mapAttrs (_: s: s.recipes or { }) sets);
    canonical = merge (lib.mapAttrs (_: s: s.canonical) sets);
    aliases = merge (lib.mapAttrs (_: s: s.aliases) sets);
    variants = mergeVariants (lib.mapAttrs (_: s: s.variants or { }) sets);
  };

  # Every prefix of every buildable version, pointing at the greatest version
  # under it.
  #
  # Names come from the version table, never from the built packages: reading a
  # package's `version` forces its `deps`, which reach back into `tvp.packages`.
  mkAliases =
    {
      pname,
      versionTable,
      canonical,
      overrides ? { },
      # Opt-in lines whose current only member has no extra version component
      # (e.g. Readline 6.2). Canonical still denotes the immutable release.
      lines ? [ ],
    }:
    let
      buildable = builtins.attrNames (
        lib.filterAttrs (_: entry: (entry.status.level or "ok") != "broken") versionTable
      );

      # The attribute name, not the version: attrName has already normalised `.`
      # and `-`, so ruby 2.0.0-p0 gives 2_0_0_p0 and its line 2_0_0 falls out.
      prefixesOf =
        version:
        let
          normal = lib.removePrefix "${pname}_" (versions.attrName pname version);
          parts = lib.splitString "_" normal;
          n = builtins.length parts;
          join = ps: "${pname}_${lib.concatStringsSep "_" ps}";
          # Record intent at emission. Never reclassify a requested name by
          # counting its underscores or inspecting its resolved derivation.
          whole = map (depth: {
            name = join (lib.take depth parts);
            inherit depth;
          }) (lib.range 1 (n - 1));
          lettered = builtins.filter (entry: entry != null) (
            map (
              depth:
              let
                match = builtins.match "([0-9]+)([a-z].*)" (builtins.elemAt parts (depth - 1));
              in
              if match == null then
                null
              else
                {
                  name = join (lib.take (depth - 1) parts ++ [ (builtins.head match) ]);
                  inherit depth;
                }
            ) (lib.range 1 n)
          );
          # Proper prefixes already occur in whole/lettered. An explicit line
          # only adds the full prefix when today's member has no finer part.
          explicitWhole = lib.optional (lib.elem normal lines) {
            name = join parts;
            depth = n;
          };
        in
        whole ++ lettered ++ explicitWhole;

      # selector -> greatest table version plus its known emitted prefix level.
      best = lib.foldl' (
        acc: version:
        lib.foldl'
          (
            a: entry:
            if !(a ? ${entry.name}) || builtins.compareVersions version a.${entry.name}.version > 0 then
              a
              // {
                ${entry.name} = {
                  inherit version;
                  inherit (entry) depth;
                };
              }
            else
              a
          )
          acc
          (
            [
              {
                name = pname;
                depth = 0;
              }
            ]
            ++ prefixesOf version
          )
      ) { } buildable;

      generated = lib.mapAttrs (
        selector: choice:
        let
          # Only pure table data determines the alias and its intent. Reading
          # canonical.*.version/pname/deps here would introduce fixed-point cycles.
          inherit (choice) version depth;
        in
        tagSelection {
          namespace = "packages";
          inherit selector pname version;
          prefix = if depth == 0 then null else lib.removePrefix "${pname}_" selector;
          prefixDepth = depth;
          kind =
            if depth == 0 then
              "latest"
            else if depth == 1 then
              "major"
            else if depth == 2 then
              "minor"
            else
              "finer";
          canonical = versions.attrName pname version;
        } canonical.${versions.attrName pname version}
      ) best;
    in
    generated
    // lib.mapAttrs (
      selector: package:
      tagSelection (
        (package.__tvpSelection or { })
        // {
          namespace = "packages";
          inherit selector pname;
          kind = "override";
          operation = "alias-override";
        }
      ) package
    ) overrides;

}
