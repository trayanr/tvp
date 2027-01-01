# Pure interface contracts. Model paths are never built.
{ lib, builder }:
let
  tests = import ../tests.nix { inherit lib; };
  data = builtins.toFile "owned-test-model" "data";
  pkg = name: {
    inherit name;
    outPath = "${data}/${name}";
  };
  compiler =
    name:
    (pkg name)
    // {
      bintools = pkg "binutils";
      libc = pkg "libc";
      runtimeDirectories = [ "${data}/${name}/lib" ];
      defaultHardeningFlags = [ ];
    };
  base = builder.base {
    name = "test-model";
    platform = {
      system = "x86_64-linux";
      config = "x86_64-unknown-linux-gnu";
      isMusl = false;
    };
    compiler = compiler "cc";
    shell = pkg "shell";
    tools = [ ];
  };
  coreutils = pkg "coreutils";
  package = (pkg "package") // {
    pname = "package";
    version = "1";
  };
  context = tests.forBase { inherit builder base coreutils; };
  spec = {
    inherit package;
    name = "value";
    script = "printf value";
    expected = "value";
  };
  p = context.mkTest spec;
  changedBase = base.override {
    compiler = compiler "changed";
    shell = pkg "other-shell";
  };
  changed =
    (tests.forBase {
      inherit builder coreutils;
      base = changedBase;
    }).mkTest
      spec;
  tool = (pkg "tool") // {
    buildEnvironment = _: { values.PROBE = "tool"; };
  };
  library = (pkg "library") // {
    development.libraries = [ (pkg "public") ];
  };
  withInputs = context.mkTest (
    spec
    // {
      tools = [ tool ];
      libraries = [ library ];
      environment.values.PROBE = "override";
    }
  );
  step = builtins.head withInputs.buildSteps;
  suite = context.mkSuite {
    inherit package;
    tests.value = builtins.removeAttrs spec [
      "name"
      "package"
    ];
    tests.empty = {
      script = ":";
      expected = "";
    };
  };
  batch = context.mkBatch {
    name = "model";
    inherit suite;
  };
  upstream = context.mkTest (spec // { scope = "upstream"; });
  selected = tests.installedChecks {
    upstream = p;
    upstream-tags = p;
    regression = upstream;
    legacy.upstreamExecution = throw "execution must stay lazy";
    raw.passthru.upstreamExecution = throw "execution must stay lazy";
    custom.passthru.scope = "upstream";
  };
  productions = {
    package = {
      outputs = [
        "out"
        "dev"
      ];
      out = pkg "final";
      dev = pkg "headers";
    };
    artifact.out = pkg "compiled";
  };
  catalogue = context.mkBatch {
    name = "catalogue";
    inherit productions;
    checks = suite;
  };
  combined = context.mkBatch {
    name = "catalogue";
    suite = suite // {
      produce-package-out = productions.package.out;
      produce-package-dev = productions.package.dev;
      produce-artifact-out = productions.artifact.out;
    };
  };
  replacement = package // {
    pname = "replacement";
    outPath = "${data}/replacement";
  };
  changedPackage = p.override { package = replacement; };
  replacementSuite = {
    replacement = suite.empty;
  };
  changedBatch = batch.override { suite = replacementSuite; };
  rejects = value: !(builtins.tryEval (builtins.deepSeq value true)).success;
  results = {
    direct = !(p ? stdenv) && !(p ? mkDerivation) && !(p ? runCommand);
    interface =
      builtins.attrNames context == [
        "fixtures"
        "mkBatch"
        "mkSuite"
        "mkTest"
        "mkUpstream"
      ];
    selectedCompiler =
      p.compiler == base.compiler
      && p.tvp.cc == base.compiler
      && changed.compiler == changedBase.compiler
      && changed.drvPath != p.drvPath;
    selectedRuntime =
      changed.specification.base.runtimeDirectories == changedBase.compiler.runtimeDirectories;
    selectedShell = changed.specification.bash == changedBase.shell;
    selectedTools =
      builtins.elem tool step.tools
      && builtins.elem package step.tools
      && builtins.elem coreutils step.tools
      && withInputs.drvPath != p.drvPath;
    publicLibraries =
      map toString step.libraries == map toString [
        library
        (pkg "public")
      ];
    override = step.env.PROBE == "override";
    ccOverride =
      (builtins.head
        (context.mkTest (spec // { environment.values.CC = "/explicit/compiler"; })).buildSteps
      ).env.CC == "/explicit/compiler";
    noop =
      (p.override { }).drvPath == p.drvPath
      && (p.edit (s: s)).drvPath == p.drvPath
      && (p.editSteps (s: s)).drvPath == p.drvPath
      &&
        (
          (tests.forBase {
            inherit builder coreutils;
            base = base.override { };
          }).mkTest
          spec
        ).drvPath == p.drvPath;
    scopeIsMetadata =
      p.scope == "installed"
      && upstream.scope == "upstream"
      && upstream.passthru.scope == upstream.scope
      && upstream.drvPath == p.drvPath
      && (upstream.editSteps (steps: steps)).scope == "upstream";
    scopeSelectsChecks =
      builtins.attrNames selected == [
        "upstream"
        "upstream-tags"
      ];
    rejectsUnknownScope = rejects (context.mkTest (spec // { scope = "other"; }));
    legacyBatchArguments =
      (tests.compatibility.mkBatch {
        pkgs.tvpTestBatch = { name, suite }: builtins.attrNames suite;
        name = "legacy";
        inherit suite;
      }) == builtins.attrNames suite;
    delegatedBatch =
      (tests.compatibility.mkBatch {
        pkgs.tvpTestBatch = context.mkBatch;
        name = "catalogue";
        inherit productions;
        checks = suite;
      }).drvPath == catalogue.drvPath;
    ambiguousBatchRejected =
      rejects
        (context.mkBatch {
          name = "catalogue";
          inherit suite;
          checks = suite;
        }).drvPath;
    productionLinksRetained =
      catalogue.drvPath == combined.drvPath
      && builtins.attrNames catalogue.testSuite == builtins.attrNames suite
      && builtins.attrNames catalogue.passthru.testSuite == builtins.attrNames suite;
    productionCollisionsRejected =
      rejects
        (context.mkBatch {
          name = "catalogue";
          inherit productions;
          suite.produce-package-out = p;
        }).drvPath;
    expectedRequired = (builtins.functionArgs context.mkTest).expected == false;
    expectedType = rejects (context.mkTest (spec // { expected = 42; }));
    scriptType = rejects (context.mkTest (spec // { script = [ ]; }));
    unsafeName = rejects (
      context.mkBatch {
        name = "unsafe";
        suite."../escape" = p;
      }
    );
    suiteLeaves =
      builtins.attrNames suite == [
        "empty"
        "value"
      ]
      && suite.value.drvPath == p.drvPath;
    batchLinks =
      batch.testSuite.value.drvPath == suite.value.drvPath
      && batch.passthru.testSuite.empty.drvPath == suite.empty.drvPath;
    packageOverride =
      changedPackage.package == replacement
      && changedPackage.passthru.package == replacement
      && changedPackage.tvp.declaredDependencies.package == replacement
      && builtins.elem replacement (builtins.head changedPackage.buildSteps).tools
      && changedPackage.drvPath != p.drvPath;
    suiteOverride =
      builtins.attrNames changedBatch.testSuite == [ "replacement" ]
      && changedBatch.testSuite.replacement.drvPath == suite.empty.drvPath
      && changedBatch.passthru.testSuite.replacement.drvPath == suite.empty.drvPath
      && changedBatch.tvp.declaredDependencies.suite.replacement.drvPath == suite.empty.drvPath
      &&
        (builtins.head changedBatch.buildSteps).run == ''
          mkdir -- "$out"
          ln -s -- ${lib.escapeShellArg (toString suite.empty)} "$out"/'replacement'
        ''
      && changedBatch.drvPath != batch.drvPath;
    provenance =
      p.package == package
      && p.testName == "value"
      && p.passthru.package == package
      && withInputs.tvp.declaredDependencies.tools == [ tool ]
      && withInputs.tvp.declaredDependencies.libraries == [ library ]
      && p.tvp.declaredInfrastructure.shell == base.shell;
    contexts =
      builtins.hasContext (builtins.head batch.buildSteps).run
      && builtins.hasContext step.env.NIX_LDFLAGS;
  };
  failed = builtins.filter (n: !results.${n}) (builtins.attrNames results);
in
assert failed == [ ] || throw "Owned test contracts: ${lib.concatStringsSep ", " failed}";
results
