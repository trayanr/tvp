# Evaluated declarations, rather than grep matches or builder-specific passthru.
{
  pkgs,
  canonical,
  variants,
  construction,
  compositions ? { },
  buildTestSupport ? { },
}:
let
  inherit (pkgs) lib;
  plain = builtins.unsafeDiscardStringContext;
  resolved =
    dependency:
    {
      tvp = dependency ? tvp;
      family = dependency.pname or null;
      version = dependency.version or null;
      output = dependency.outputName or "out";
      drv = if (dependency.tvp.status.level or "ok") == "broken" then null else plain dependency.drvPath;
      out = if (dependency.tvp.status.level or "ok") == "broken" then null else plain dependency.outPath;
    }
    // lib.optionalAttrs (dependency.isFromMinBootstrap or false) {
      origin = "source-bootstrap";
      evidence = if dependency ? evidence then plain (toString dependency.evidence) else null;
    };
  rows =
    scope: consumer: package:
    lib.mapAttrsToList (dependency: value: {
      inherit consumer dependency;
      dependencyScope = "recipe";
      consumerVersion = package.version or null;
      definition = package.tvp.definition or null;
      family = package.pname or null;
      scope =
        if (package.tvp.status.level or "ok") == "broken" then
          "broken"
        else
          value.__tvpSelection.category or scope;
      ownerScope = scope;
      selection = value.__tvpSelection or null;
      resolved = resolved value;
      reason =
        package.tvp.dependencyReasons.${dependency} or value.__tvpSelection.reason or (
          if scope == "construction" then
            "Explicit private bootstrap/construction profile dependency."
          else
            null
        );
    }) (package.tvp.declaredDependencies or { });
  namespace =
    scope: entries:
    lib.concatLists (
      lib.mapAttrsToList (
        consumer: package:
        rows scope consumer package
        ++
          map
            (
              edge:
              edge
              // {
                dependencyScope = "test";
                dependency = "test:${edge.dependency}";
              }
            )
            (
              rows scope consumer (
                package
                // {
                  tvp = package.tvp // {
                    declaredDependencies = package.tvp.declaredTestDependencies or { };
                  };
                }
              )
            )
      ) entries
    );
  owners =
    scope: entries:
    lib.mapAttrsToList (consumer: package: {
      inherit consumer;
      scope = if (package.tvp.status.level or "ok") == "broken" then "broken" else scope;
      ownerScope = scope;
      family = package.pname or null;
      version = package.version or null;
      definition = package.tvp.definition or null;
      base = package.tvp.base or null;
      status = package.tvp.status or null;
      dependencies = builtins.attrNames (package.tvp.declaredDependencies or { });
      testDependencies = builtins.attrNames (package.tvp.declaredTestDependencies or { });
    }) entries;
  # SDKs expose a list of linked components. Package compositions such
  # as PHP profiles instead have normal declared dependencies.
  profilesByKind = builtins.partition (name: compositions.${name} ? components) (
    builtins.attrNames compositions
  );
  sdkProfiles = lib.getAttrs profilesByKind.right compositions;
  packageProfiles = lib.getAttrs profilesByKind.wrong compositions;
  profileOwners =
    scope: entries:
    lib.concatLists (
      lib.mapAttrsToList (
        profile: packages:
        owners scope (
          lib.mapAttrs' (name: package: lib.nameValuePair "${profile}/${name}" package) packages
        )
      ) entries
    );
  profiles =
    scope: entries:
    lib.concatLists (
      lib.mapAttrsToList (
        profile: packages:
        namespace scope (
          lib.mapAttrs' (name: package: lib.nameValuePair "${profile}/${name}" package) packages
        )
      ) entries
    );
  supportRows =
    scope: entries:
    lib.concatLists (
      lib.mapAttrsToList (
        consumer: package:
        map (
          dependency:
          let
            value = package.tvp.declaredInfrastructure.${dependency} or null;
            isPackage = lib.isDerivation value;
            isDerivedString = builtins.isString value && builtins.hasContext value;
          in
          {
            inherit scope consumer dependency;
            family = package.pname or null;
            definition = package.tvp.definition or null;
            role =
              if isPackage then
                "derivation"
              else if isDerivedString then
                "derived-string"
              else
                "helper";
            kind =
              if isPackage && !(value ? tvp) then
                "foreign"
              else if isPackage || isDerivedString then
                "unknown"
              else
                null;
            selection = if builtins.isAttrs value then value.__tvpSelection or null else null;
            resolved =
              if isPackage then
                resolved value
              else if isDerivedString then
                {
                  tvp = null;
                  family = null;
                  version = null;
                  drv = null;
                  out = plain value;
                  output = null;
                  context = builtins.getContext value;
                }
              else
                null;
            details =
              if isDerivedString then
                "Generated infrastructure string: producer context is known, requested package selector is not available."
              else if !isPackage then
                "Non-derivation builder helper; not a package dependency selection. Origin is not inferred."
              else
                null;
            reason = if builtins.isAttrs value then value.__tvpSelection.reason or null else null;
          }
        ) (package.tvp.infra or [ ])
      ) entries
    );
  # Owned tests expose actual stage roles, not a synthetic nativeBuildInputs.
  # Deduplicate by selected output, retaining every role in deterministic order.
  ownedTestInputs =
    test:
    let
      spec = test.specification;
      base = spec.base;
      compiler = if base ? compiler then base.compiler else base.stdenv.cc;
      role =
        name: values:
        map (value: {
          inherit value;
          role = name;
        }) values;
      steps = import ./build-steps.nix;
      parts = steps.partition test.buildSteps;
      active = steps.active (parts.first ++ parts.second);
      declared =
        role "shell" [ spec.bash ]
        ++ role "coreutils" [ spec.coreutils ]
        ++ role "compiler" [ compiler ]
        ++ role "compiler-binutils" [ compiler.bintools ]
        ++ role "compiler-libc" [ compiler.libc ]
        ++ role "runtime-directory" (compiler.runtimeDirectories or [ ])
        ++ role "base-tool" (if base ? compiler then base.baselineTools else base.stdenv.initialPath)
        ++ lib.concatMap (
          step: role "step-tool" (step.tools or [ ]) ++ role "step-library" (step.libraries or [ ])
        ) active;
      key = value: plain (toString value);
      values = lib.foldl' (
        acc: input:
        let
          k = key input.value;
        in
        if test ? package && k == toString test.package then
          acc
        else
          acc
          // {
            ${k} = {
              inherit (input) value;
              roles = lib.unique ((acc.${k}.roles or [ ]) ++ [ input.role ]);
            };
          }
      ) { } declared;
    in
    map (k: values.${k}) (lib.attrNames values);
  # Read the actual evaluated mkTest inputs as well as recipe.testDeps. The
  # Package-under-test identity is explicit mkTest metadata. Exclude that
  # output wherever it occurs, including after a native-input override.
  testSupportRows =
    scope: entries:
    lib.concatLists (
      lib.mapAttrsToList (
        consumer: package:
        lib.concatLists (
          lib.mapAttrsToList (
            testName: test:
            lib.imap0
              (
                i: input:
                let
                  value = input.value;
                in
                {
                  inherit consumer testName;
                  ownerScope = scope;
                  scope = if (package.tvp.status.level or "ok") == "broken" then "broken" else scope;
                  dependency = "test:${testName}:input-${toString i}";
                  dependencyScope = "test-support";
                  family = package.pname or null;
                  definition = package.tvp.definition or null;
                  role =
                    if input ? roles then
                      "owned-test-input"
                    else if lib.isDerivation value then
                      "test-input"
                    else
                      "test-input-value";

                  selection = if builtins.isAttrs value then value.__tvpSelection or null else null;
                  resolved =
                    if lib.isDerivation value then
                      resolved value
                    else
                      {
                        tvp = null;
                        family = null;
                        version = null;
                        output = null;
                        drv = null;
                        out = if builtins.isString value || builtins.isPath value then plain (toString value) else null;
                        context = if builtins.isString value then builtins.getContext value else { };
                        type = builtins.typeOf value;
                      };
                  reason = if builtins.isAttrs value then value.__tvpSelection.reason or null else null;
                  details =
                    if builtins.isAttrs value && value ? __tvpSelection then
                      null
                    else
                      "The evaluated test input has no requested-selector tag; its identity is recorded without inferring intent.";
                }
                // lib.optionalAttrs (input ? roles) { inherit (input) roles; }
              )
              (
                if test ? specification then
                  ownedTestInputs test
                else
                  map (value: { inherit value; }) (
                    if test ? package && lib.isDerivation test.package then
                      lib.filter (value: !(lib.isDerivation value && value.outPath == test.package.outPath)) (
                        test.nativeBuildInputs or [ ]
                      )
                    else
                      test.nativeBuildInputs or [ ]
                  )
              )
          ) (package.tests or { })
        )
      ) entries
    );
  profileTestSupport =
    scope: entries:
    lib.concatLists (
      lib.mapAttrsToList (
        profile: packages:
        testSupportRows scope (
          lib.mapAttrs' (name: package: lib.nameValuePair "${profile}/${name}" package) packages
        )
      ) entries
    );
  profileSupport =
    scope: entries:
    lib.concatLists (
      lib.mapAttrsToList (
        profile: packages:
        supportRows scope (
          lib.mapAttrs' (name: package: lib.nameValuePair "${profile}/${name}" package) packages
        )
      ) entries
    );
  # Scoped checks must not force every unrelated package test just to inspect
  # their own explicitly registered support providers.
  buildTestSupportRows = lib.mapAttrs (
    consumer: dependencies:
    lib.mapAttrsToList (dependency: value: {
      inherit consumer dependency;
      scope = "build-test-support";
      selection = value.__tvpSelection or null;
      resolved = resolved value;
      reason = value.__tvpSelection.reason or null;
      details = "Explicit repository check or CLI runtime input.";
    }) dependencies
  ) buildTestSupport;

in
{
  schema = 1;
  buildTestSupport = buildTestSupportRows;
  consumers =
    owners "ordinary" canonical
    ++ profileOwners "public-variant" variants
    ++ profileOwners "construction" construction.variants
    ++ lib.mapAttrsToList (consumer: package: {
      inherit consumer;
      scope = "composition";
      ownerScope = "composition";
      family = "android-sdk";
      version = null;
      definition = consumer;
      base = null;
      status = null;
      dependencies = lib.imap0 (i: _: "component-${toString i}") package.components;
      testDependencies = [ ];
    }) sdkProfiles
    ++ owners "composition" packageProfiles;
  edges =
    namespace "ordinary" canonical
    ++ profiles "public-variant" variants
    ++ profiles "construction" construction.variants
    ++ lib.concatLists (
      lib.mapAttrsToList (
        consumer: package:
        lib.imap0 (i: value: {
          inherit consumer;
          consumerVersion = null;
          definition = consumer;
          family = "android-sdk";
          scope = "composition";
          ownerScope = "composition";
          dependency = "component-${toString i}";
          selection = value.__tvpSelection or null;
          resolved = resolved value;
          reason = "Released SDK artifact/profile selection; preserves the declared SDK composition.";
        }) package.components
      ) sdkProfiles
    )
    ++ namespace "composition" packageProfiles;
  support =
    lib.concatLists (builtins.attrValues buildTestSupportRows)
    ++ supportRows "ordinary" canonical
    ++ profileSupport "public-variant" variants
    ++ profileSupport "construction" construction.variants
    ++ testSupportRows "ordinary" canonical
    ++ profileTestSupport "public-variant" variants
    ++ profileTestSupport "construction" construction.variants;
}
