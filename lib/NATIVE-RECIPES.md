# Writing an ordinary package family

Use `tvp.lib.package` for ordinary package families. [MPFR](../pkgs/libraries/mpfr/default.nix)
is a complete example. [Readline](../pkgs/libraries/readline/default.nix)
also declares an alias line and a named variant. [PHP extensions](../pkgs/runtimes/php/extensions/README.md)
use `tvp.lib.php.extension` for PHP SDK selection. The
[rollout plan](AUTHORING-MIGRATION.md) records remaining runtime and base
qualification work.

[STRUCTURE.md](../STRUCTURE.md) defines repository layout and admission rules;
[output helpers](native-output-steps.md) and [owned tests](owned-tests.md) describe
the focused execution APIs.

## The package shape

MPFR has one family index, two complete era builders and one test suite:

```text
mpfr/
  default.nix
  build-2.4.2.nix
  build-4.0.2.nix
  tests/
    default.nix
    fixtures/
```

| Location | Responsibility |
|---|---|
| `default.nix` | Inline complete recipe records, literal versions/hashes, one source factory, one test factory, canonical packages and generated aliases. |
| `build[-VERSION].nix` | A complete ordered procedure, its stable feature/layout/interface facts, package-specific inputs and small customization arguments. |
| Selected base | Compiler, libc/runtime, platform, Bash/Coreutils, standard tool choices and environment contributions. |
| Shared `lib/` | Execution, step/output helpers, provider tracking and test construction. |
| Package `tests/` | Assertions, fixtures and independent upstream execution/acceptance for the effective package. |

The ordinary family index lists builders and package-specific TVP dependencies.
The constructor, platform, ordinary base, standard tools and helper/test wiring
are implicit defaults. A table states a different construction generation or real
provider profile explicitly when required; it must not silently replace one with
a lighter generation. These exceptions are recorded in MIG-025. Stable facts
belong in the appropriate era builder; small
release exceptions belong in the table. Copy complete recipe records and builders
when a real difference calls for them, rather than hiding choices in a `common`
overlay or importing one era builder into another.

Use `build.nix` if the family has one procedure. Add versioned files for coherent
source/build/install eras, not simply for every release or major version. Extra
directories need a concrete purpose, such as source patches, package-specific
helpers or large release data. Construction inputs and public profiles should
share a complete procedure when
their actual requirements match. Construction callers select an explicit earlier
base and dependencies through `family.instantiate`; they do not keep a second
version table or constructor closure. Actual source-bootstrap stages remain
separate, with their required providers recorded explicitly.

The builder's `buildFeatures`, `sourceLayout` and `installedInterface` group its
effective facts. Use descriptive groups where they help; these names are not a
requirement to add empty records to every package. Defaults are appropriate for
real local choices. A bundle overridden by every era belongs in separate builders.

The artifact contains compiled/installed production state. The final package adds
output repairs after `steps.split`. Installed tests depend on that final package;
checkpoint-backed upstream tests restore the artifact in their own derivations.
Recorded source-reconstruction and pre-split exceptions remain isolation debt. A test-only edit must
not invalidate either production stage. The shared test machinery supplies the
runner; package assertions are written once per family and reused across its
versions, with separate results for different derivations.

## Definitions contain the actual choices

Each block in `versions` names its builder, package dependencies and release
hashes. Put compatibility options and patches beside the releases that need
them. When two blocks need the same constraint, name the constrained dependency
once and select it explicitly in both blocks. Keep `tvp.lib` visible at call
sites and avoid introducing a second name for the library.

For example, MPFR 2.4.2 and 3.0.1 use headers that require the GMP 5.0 line.
MPFR 3.1.6 uses the same builder with GMP 6 and an extra source script. Keeping
`deps.gmp` in each block makes the change visible without opening the builder.

## Register sources and tests once

This abbreviated MPFR example shows two releases with a common definition.
The [full recipe](../pkgs/libraries/mpfr/default.nix) also handles historical
archive formats in its discovery settings.

```nix
{ tvp, ... }:
tvp.lib.package {
  pname = "mpfr";
  tests = import ./tests;

  versions = [
    {
      builder = ./build-4.0.2.nix;
      deps.gmp = tvp.packages.gmp_6;
      releases = {
        "4.2.1" = "sha256-J3gHNTpnJpeJlpRa8T5Sgp46vXqaW3+yeTiU4Y8fy7I=";
        "4.2.2" = "sha256-tnugOD736KhWNzTi6InvXsPDuJigHQD6CmhprYHGzgE=";
      };
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://mirrors.kernel.org/gnu/mpfr/";
    archive = "mpfr-{version}.tar.xz";
  };
}
```

Add a release hash to an existing block if all its inputs still apply. If the
inputs change, start a new block. A single release can use
`releases."3.1.6" = "sha256-…";`. A `status` beside `releases` applies to the
entire block. For a single exception, put `sha256` and `status` together in
that release's value.

[The registration helper](package.nix) derives the definition label from the
earliest version in a block. Omitted `deps` defaults to an empty set. The result
exposes `recipes.${pname}`, `canonical`, `aliases` and `instantiate`.

Add any of these fields beside `versions` when needed.

- `aliasLines = [ "6_2" ];` gives Readline a moving 6.2 selector even when its
  only member is 6.2 itself.
- `profiles.lib-only.versions."1.72.0".opts.hpackTools = false;` adds a
  [named build](../STRUCTURE.md#named-package-variants) to nghttp2. Each
  profile may override dependencies or options per release. It inherits the
  release's base unless it declares another one. Profiles add `variants` to
  the registration result.
- `interface = import ./interface.nix { inherit tvp; };` gives each selected
  [Ruby](../pkgs/runtimes/ruby/default.nix) its own language helpers.

Download and release-discovery information live together in the source definition.
Catalogue admission requires configured discovery or an explicit documented source
exception. Inspect the evaluated upstream manifest and verify the live feed before
completing a family update.
`sources.directory` shares an archive directory and filename template;
`sources.archive` can declare independent download and discovery locations. An
explicit discovery parser can cover historical archive formats and release policy,
as MPFR's actual definition does. Hashes remain in the version table. See
[package sources](sources/README.md) for both forms and exceptional fetchers.

A test function receives `{ package, lib, context }`. It returns named test
derivations, usually through `context.mkSuite`; capability-specific tests use the
effective package's declared features. Each release gets tests of its own final
output. Writing the suite once does not reuse another version's test result.

The test runner is shared globally. MPFR's version, arithmetic and optional
Float128 assertions are declared once in [its suite](../pkgs/libraries/mpfr/tests/default.nix).
Independent upstream acceptance stays a normal test leaf, built through the shared
`context.mkUpstream { inherit package; }` checkpoint consumer. Diagnostics go to
stderr; stdout is compared exactly with the declared `expected` string. Failed
commands and pipelines stay failures. Expected trailing newlines are not supported.

## What the selected build context supplies

The catalogue binds the ordinary-family context once. Definitions do not repeat:

- the owned constructor;
- the base/compiler and platform selection;
- the standard `tvp` and `lib` helper arguments;
- Bash, Coreutils and Binutils from the selected base;
- Make, Tar, XZ/Gzip/Bzip2, Patch, text tools, Python and Patchelf from `base.tools`;
- the test context, derived from the effective package.

Only declared constructor arguments receive defaults. Bound helpers and tools come
from `tvp.builder.forBase final.base`. There is no host PATH search, hook execution
or filesystem-based dependency discovery. Package-specific tools
and libraries belong in `deps`, using TVP package selectors. Common tool selections
live once in the [base's standard tool set](../bases/source-gnu/standard-tools.nix);
MPFR definitions therefore only select GMP and compatibility options.
Resolved standard providers remain visible in `tvp.declaredDependencies`.

A compatible ordinary base exposes a lazy named `tools` catalogue, platform facts
and the pure environment interface. `tools.gcc` is the complete selected compiler
driver, including its Binutils, libc/runtime and hardening contract; it is not the
raw GCC artifact. Generic `compiler`, `shell` and `coreutils` fields derive from
`tools.gcc`, `tools.bash` and `tools.coreutils`. They are not separate selections.
`standardTools` remains a temporary derived compatibility alias, with its old
overrides accepted; new code uses `tools`.

Standard defaults are resolved on each constructor call. `.override { base =
otherBase; }` recomputes them; explicit argument replacements take precedence.
Named tool overrides merge by role:

```nix
base.override { tools.gnumake = otherMake; }

base.edit (s: s // {
  tools = s.tools // { gnumake = otherMake; };
})
```

Base edits reconstruct the selected commands and provider tracking. Selecting
`tools.gcc` replaces the whole driver. Unsupported partial Binutils/libc edits
are rejected when they disagree with that driver; changing metadata alone cannot
rebind the executable wrapper. Select a coherently constructed driver instead.

Default resolution stays lazy: each procedure receives only its declared roles,
and each step names its actual tools. The existing explicit `baselineTools` are
preserved internally. Merely adding another catalogue entry does not put it on
PATH, force it or add it to the production derivation. A tool building itself must
select its earlier construction provider explicitly.

The root resolves the system once; ordinary selection is `tvp.bases.gcc_16.full`,
without a repeated system argument. Effective platform facts remain inspectable
on the base. Current support is native x86_64 GNU/Linux; additional architectures
and genuine recipe restrictions need their own support and validation.

Base selectors follow package version spelling. `tvp.bases.gcc_16_2_0.full`
selects the exact compiler release; `tvp.bases.gcc_16.full` selects the latest
registered GCC16 release. The other major aliases are `gcc_4`, `gcc_9` and
`gcc_13`; `gcc_4` currently resolves to `gcc_4_9_4`. Only major aliases are
published. An exact selector keeps its named compiler release; major aliases may
advance. Both expose the same available stages for the selected release.


Construction calls use the same family definition before a public package is created:

```nix
family.instantiate {
  version = "4.2.2";
  base = earlierBase;
  deps.gmp = earlierGmp;
}
```

This replaces dependency choices before evaluation, avoiding a lookup of the final
compiler being constructed. `tvp.bases.gcc_16` exposes the real `seed`, `runtime`,
`reduced` and `full` stages; `tvp.bases.default` is its `full` context.
GCC4, GCC9 and GCC13 expose one actually produced `full` context each. Their
source-built compilers use the earlier closed GNU16 generation; build order is
independent of compiler version order. No earlier compiler stages are fabricated.
See [compiler-family bases](../bases/tiers/README.md).

All ordinary families, including explicit construction callers and public variants,
use the same current family definition. A `constructionRecipe`, retained version
table or separate old constructor is not part of that API. Remaining private
`tvp.__legacyBases` views support low-level fixtures and source-bootstrap protocols,
not ordinary package-family selection. Direct `tvp.builder` calls remain available
for specialized construction work.

The shared family test factory uses the effective package context. Callers may
replace the suite or its test-only inputs without rebuilding production:

```nix
package.mkTests.override { tests = otherSuite; }
package.mkTests.override { locale = otherLocale; }
```

A factory is applied to the package being tested. Extra options reach
`package.testConfiguration`; replacements matching declared `testDeps` also reach
`package.tvp.declaredTestDependencies`. Test assertions remain in one suite module
per family. Do not add an index-local factory wrapper to handle a provider edit.
The [uniform family check](tests/uniform-package-families.nix) rejects captured old
indexes and recipes outside the shared family model. It does not certify runtime
behavior or compiler conformance.

## Public dependencies and bootstrap cycles

Ordinary dependencies select `tvp.packages`, including an explicit version line
when compatibility or bootstrapping requires it. Such constraints state why.
Replacing a retained construction tool with an ordinary producer changes the
build inputs and can require rebuilding; identical version numbers do not imply
identical derivations.

For example, the base's build-host AWK comes from the explicit earlier generation;
a final Gawk alias can depend on MPFR and make MPFR build itself. Patchelf, Gzip
and File also need MPFR-free AWK providers when they precede MPFR in that graph.
These build-tool choices belong to the base assembly, while ordinary library
dependencies still select `tvp.packages`. Bootstrap providers elsewhere retain
their explicit earlier construction and compatibility choices. Equal source
versions do not establish equal provider identities.

## Customization

`.override` replaces procedure arguments, including supplied standard defaults.
A function receives the resolved arguments. `.edit` transforms the published
specification; `.editSteps` and `.editRuntime` transform its plan and runtime.
Edits replay after argument overrides. Unknown arguments, missing step targets
and duplicate names fail. Named outputs and tests follow the customized package.
`overrideAttrs` is not an owned-package interface.

### Step inspection and editing

Start with `tvp steps ruby_2_7_0` or `tvp steps ruby_2_7_0 ruby.configure`.
In a downstream flake, the same plan is available through the public library.

```nix
let
  inherit (tvp.lib) steps;
  ruby = tvp.packages.${system}.ruby_2_7_0;
in {
  names = steps.names ruby.buildSteps;
  configure = steps.get "ruby.configure" ruby.buildSteps;
  customized = ruby.editSteps (steps.apply [
    (steps.disable "output.strip")
    (steps.insertAfter "ruby.relocate" [
      { name = "local.verify"; run = ''test -x "$out/bin/ruby"''; }
    ])
  ]);
}
```

`steps.modify` merges only the fields returned by the callback. This preserves
the step's tools, environment and working directory when changing its command.

```nix
ruby.editSteps (steps.modify "ruby.configure" (step: {
  run = step.run + "\necho 'Configured Ruby'\n";
}))
```

Use `steps.enable`, `steps.insertBefore`, `steps.append`, `steps.delete` or
`steps.replace` for other edits. A replacement supplies a complete step.
Changing a command before the split changes the compilation artifact. Edits
after the split reuse that artifact.

### Build features

A recipe declares the keys it supports in `editableFeatures`. Run
`tvp dependencies jansson_2_15_1 --details` to see the editable values.
JSON includes the full `buildFeatures` record and the allowed keys. Other
features describe what the recipe guarantees or derives from an input.
Changing those fields directly, removing a key or adding a typo fails at
evaluation time.

```nix
let
  jansson = tvp.packages.${system}.jansson_2_15_1;
in {
  sharedOnly = jansson.override { static = false; };
  equivalent = jansson.edit (spec: spec // {
    buildFeatures = spec.buildFeatures // { static = false; };
  });
}
```

Both forms disable static linking and select a check for the absence of the
archive. When adding an editable feature, use its value from
`final.buildFeatures` in the procedure and adapt the affected tests to the
effective package. Only builders that declare a `buildFeatures` argument
accept nested feature overrides.

### Inputs and providers

Argument overrides replace package inputs. Base edits also rebind automatic tools,
helpers, commands, metadata and attached tests from the effective specification:

```nix
mpfr.edit (spec: spec // {
  base = spec.base.override { tools.gnumake = myMake; };
})
```

Explicit procedure argument overrides retain precedence over defaults. Named steps
remain inspectable and support `editSteps`, including disabling `output.strip` or
inserting a command. Changing a step after the split only changes finalization.

Builder implementations bind helpers once with `tvp.builder.forBase final.base`.
The returned `steps` and `outputs` obtain implementation tools from that base; explicit
helper-call arguments take precedence. A builder therefore needs package inputs such
as `base`, `src`, `version` and `gmp`, rather than repeated Python/Binutils/Make
arguments. The builder collects dependency metadata from the bound providers used
by active steps and the runner. Helpers retain the role of their effective tool
arguments, including explicit replacements. Package authors declare their actual
step tools and package-specific `deps` once; no separate provider record is needed.
Unused standard providers and disabled steps stay lazy. Distinct providers used for
one role are retained as numbered metadata entries such as `gnumake#1` and
`gnumake#2`. Upstream-only plans are collected by their own test derivation, outside
production metadata.
Explicit runtime provider projections also apply to these active tool roles,
including tools supplied implicitly by the base. A projection cannot introduce
an unused or undeclared name; changing metadata alone preserves A/F identities.

The family test factory is overridable with `tests`; replacing that suite changes
validation, not package compilation. Retained factories keep their historical
interfaces. The [test reference](owned-tests.md) distinguishes these factories
from individual test derivations.

Existing source-reconstructing upstream consumers and pre-split test scaffolding
remain explicit [isolation debt](MIGRATION-DECISIONS.md#mig-026--remaining-productionupstream-isolation-and-historical-execution).
Do not infer universal checkpoint reuse from ordinary index adoption.

## Procedure and split boundaries

Procedures remain complete independent files. They receive resolved
`src`, `version`, providers and helpers and return `final: { ... }` specification
data. Their ordered `plan` contains named records and one `steps.split` marker.
Keep production order visible in one list. Name package-specific configuration or
shell fragments when that makes a step easier to read.

When a private upstream test rebuilds a contiguous production prefix, use
`steps.through "package.build" final.plan` and append test-only preparation and
checks. The helper includes the named step. Keep the artifact split at the
production output boundary.

Keep a coherent source/build/install era in its own builder instead of repeating
the same feature and layout switches in every recipe record. MPFR's
[`build-2.4.2.nix`](../pkgs/libraries/mpfr/build-2.4.2.nix) owns the older layout,
disabled Float128 and absence of pkg-config metadata;
[`build-4.0.2.nix`](../pkgs/libraries/mpfr/build-4.0.2.nix) owns the modern layout,
Float128, pkg-config metadata and SONAME 6. Both contain their complete procedure
and share generic helpers; neither imports or overrides the other. Small exceptions
remain recipe data: the extra `test-driver` in 3.1.6, older SONAME/rounding-name
interfaces and test-only C17 flags. The identical 4.2.1 and 4.2.2 choices share one
recipe record.

The effective specification groups these facts under `buildFeatures`,
`sourceLayout` and `installedInterface`. `.edit` can change a group while keeping
its other fields, for example:

```nix
tvp.packages.mpfr_4.edit (spec: spec // {
  installedInterface = spec.installedInterface // { hasPkgConfig = false; };
})
```

Generic output settings such as `stripFlags` use `.edit` or `.editSteps`; runtime
search directories use `.editRuntime`. They do not need constructor arguments in
each era builder. `.override` still changes declared recipe inputs such as GMP,
the base and upstream test policy.

These builder boundaries describe upstream eras. The artifact/final split inside
each builder describes reusable production stages. Source preparation,
compilation and installation produce the artifact. Output
relocation, stripping, interpreter/RPATH repair, wrappers and audits produce the
final package in a fresh workspace. A failed upstream test must not block either
production stage; its acceptance leaf still keeps the normal test batch red.
Check installed interfaces in the package's named tests. Keep source validation,
checks that protect later build steps, and output integrity checks in the recipe.

Single and named outputs share this boundary. Pass `outputs = final.outputs` to
`outputs.copyArtifacts`. Installed helpers accept `output = "bin"`, defaulting to
`"out"`; relative selectors and self paths belong to the selected output. Every
final output must exclude all artifact paths, including sibling artifacts.
Compiled prefix/length fields require explicit source-bound relocation. See the
[helper reference](native-output-steps.md) for precise behavior and limits.

The [low-level standalone example](examples/native-recipe.nix) demonstrates the
underlying owned constructor and installed-output operations. It explicitly
supplies wiring that `tvp.lib.package` provides for ordinary definitions. Building
it may realize uncached tools; `--offline` prevents fetching, not local builds.

This is an incremental API migration. Existing recipes may retain isolation debt
or known upstream failures; the new entry point does not waive them. MPFR retains a
compiled checkpoint in its artifact and runs upstream checks independently. The production checkpoint writer and test restore code are separate;
editing the test reader does not change A or F. Check flags and acceptance likewise
remain outside production. Other families may retain earlier isolation debt. Source
evaluation, a working compiler or an installed test does not establish full historical,
platform, hardening or catalogue qualification.


## Shared mechanical helpers

Bind the effective base once with `tvp.builder.forBase final.base`. The common
command constructor preserves ordinary editable step records:

```nix
command = steps.command { environment = final.environment; };

productionPlan = steps.sequence [
  (command "mpfr.build" ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES"'')
];
upstreamPlan = artifact: [
  (steps.restoreCheckpoint {
    name = "mpfr.restore-build-tree";
    checkpoint = "${artifact}/${checkpoint}";
  })
];
```

`steps.command` defaults to `cwd = "source"`; explicitly select another working
directory when required. A specialized compiler environment, logging prelude or
flag transformation stays explicit. `restoreCheckpoint` uses the selected Python
and the shared restoration implementation. Saving a production checkpoint remains
separate; editing its test-side reader does not alter the production procedure.

`steps.makeInDirectories` renders one Make command per directory in the order
listed in the recipe. Call it with a target such as `"all"` or `"install"` inside
the corresponding step. Use `beforeTarget` and `afterTarget` for directory-specific
shell argument fragments such as `afterTarget."." = "SUBDIRS=."`.

Archive trackers with literal prefix/suffix parsing can use
`tvp.lib.versions.fromArchiveName { prefix = "m4-"; suffixes = [ ".tar.gz" ]; }`.
It only extracts the version. `include` retains release/prerelease policy, and
custom tag/regex rules remain explicit. Family indexes that do not use the supplied
Nixpkgs package set take `{ tvp, ... }`.

Test contexts expose lazy `fixtures.sentinel`, `fixtures.alternateSource`, and
`fixtures.gnuLocale`. Effective test-provider replacements take precedence;
`locale` remains the caller option for the GNU locale fixture. The shared GNU
fixture retains the existing glibc 2.39 locale-data source and requires a GNU-libc
test base with `localedef` and `locale`. This is not automatic locale/architecture
support for every possible base. Explicit earlier-base fixture selections remain
in `testDeps`. Named common fixtures are also available through
`tvp.lib.tests.fixtures` for declarations of those test-only dependencies.
