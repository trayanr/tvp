# Metadata-only fixtures: poisoned siblings prove exact-root selection is lazy.
{ lib }:
let
  select = import ../dependency-selection.nix;
  fake = name: {
    type = "derivation";
    drvPath = "/nix/store/00000000000000000000000000000000-${name}.drv";
    outPath = "/nix/store/00000000000000000000000000000000-${name}";
    outputs = [
      "out"
      "dev"
    ];
  };
  a = fake "a";
  broken = {
    tvp.status = {
      level = "broken";
      reason = "fixture";
      needs = [ ];
    };
    drvPath = throw "broken recipe must not be evaluated";
  };
  poison = throw "unselected namespace or package was evaluated";
  context = {
    inherit lib;
    canonical = {
      selected = a;
      unrelated = poison;
    };
    variants = poison;
    bases = poison;
    construction = poison;
    compositions = poison;
    tools = poison;
    checks = poison;
    smokeBatches = poison;
  };
  focused = select context [ "packages.selected" ];
  project = manifest: manifest.roots;
  allContext = {
    inherit lib;
    canonical = {
      selected = a;
      inherit broken;
    };
    variants = {
      profile.selected = a;
    };
    bases = {
      real = {
        name = "real";
        stdenv = a;
        components.compiler = a;
        bootstrap.seed = a;
        consumerPackages.runtime = a;
      };
      alias = {
        name = "real";
        stdenv = a;
        components = poison;
      };
    };
    construction = {
      bases.earlier = {
        stdenv = a;
        components.c = a;
        bootstrap.seed = a;
        consumerPackages.p = a;
      };
      variants.profile.p = a;
    };
    compositions.fixture = a;
    tools.fixture = a;
    checks.fixture = a;
    smokeBatches.fixture = a;
  };
  canonical = select allContext [ "@canonical" ];
  all = select allContext (
    map (scope: "@${scope}") [
      "canonical"
      "variants"
      "composition"
      "construction"
      "bases"
      "tools"
      "checks"
      "smoke"
    ]
  );
  rejects = labels: !(builtins.tryEval (builtins.deepSeq (select allContext labels) true)).success;
  contracts = {
    lazyExactRoot = builtins.deepSeq focused true;
    onlySelectedRoot = builtins.attrNames focused.roots == [ "packages.selected" ];
    defaultOutput = focused.roots."packages.selected".outputs == [ "out" ];
    explicitRegistrationCoverage =
      focused.registrationScope == "selected-roots"
      && focused.outputRegistrations == [ ]
      && focused.borrowed == [ ];
    defaultGroup = project (select allContext [ ]) == project canonical;
    brokenRootRetained =
      canonical.roots."packages.broken".drv == null
      && canonical.roots."packages.broken".status.reason == "fixture";
    brokenRootExcludedFromGroup = canonical.groups.canonical == [ "packages.selected" ];
    allGroups =
      builtins.attrNames all.roots == [
        "bases.alias"
        "bases.real"
        "bootstrap.real.seed"
        "bootstrapBases.earlier"
        "bootstrapComponents.earlier.c"
        "bootstrapConsumers.earlier.p"
        "bootstrapStages.earlier.seed"
        "bootstrapVariants.profile.p"
        "checks.fixture"
        "components.real.compiler"
        "compositions.fixture"
        "consumers.real.runtime"
        "packages.broken"
        "packages.selected"
        "packages.selected.variants.profile"
        "smoke.fixture"
        "tools.fixture"
      ];
    namedOutput =
      (select
        (allContext // { canonical.selected = a // { outputName = "dev"; }; })
        [ "packages.selected" ]
      ).roots."packages.selected".outputs == [ "dev" ];
    toolOutputs = (select allContext [ "tools.fixture" ]).roots."tools.fixture".outputs == [
      "out"
      "dev"
    ];
    variantRoot =
      let
        label = "packages.selected.variants.profile";
        exact = select (context // { variants = allContext.variants // { unrelated = poison; }; }) [ label ];
        group = select allContext [ "@variants" ];
      in
      builtins.attrNames exact.roots == [ label ]
      && exact.roots.${label}.scope == "variants"
      && exact.roots.${label}.drv == a.drvPath
      && group.groups.variants == [ label ]
      && group.roots == exact.roots;
    invalidRoot =
      rejects [ "packages.missing" ]
      && rejects [ "packages" ]
      && rejects [ "@unknown" ]
      && rejects [ "variants.profile.selected" ]
      && rejects [ "packages.selected.variants.missing" ];
    repeatedLabels =
      project (select context [ "packages.selected" "packages.selected" ]) == project focused;
  };
  failed = builtins.filter (name: !contracts.${name}) (builtins.attrNames contracts);
in
assert
  failed == [ ]
  || throw "Focused dependency selection contracts: ${lib.concatStringsSep ", " failed}";
contracts
