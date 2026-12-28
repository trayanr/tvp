# TVP 

This flake/repo is used to contain old packages that have been dropped.
Mainly for dev and build tools.

## Reason
Sometimes just using old packages doesn't work (e.g. Some old versions of ruby are inaccessible since there were change to flakes).
Or just overriding parameters is too difficult.
Or maybe they are difficult to find.
While nowadays you can create a nix flake and lock it so that the version will remain the same, trying to bring an old projects to a flake is difficult.

## Usage

```sh
nix build github:trayanr/tvp#ruby_2_7_0
nix shell github:trayanr/tvp#ruby_2_7_0
```

Use `canonical.ruby_2_7_0` when you require exactly Ruby 2.7.0.
Public full names are fallbacks and can be shadowed by a generated line alias (for
example, `openssl_1_1_1` follows the 1.1.1 letter releases). Aliases (`ruby_2_7`, `ruby_2`,
`ruby`) follow the latest packaged, non-broken release in that line. Pin the TVP commit
in your flake lock to fix the dependencies and build environment too.

Select a named build through the package version.

```sh
nix build github:trayanr/tvp#ghc_9_14_2.variants.nativeBignum
```

In a downstream flake, use
`tvp.packages.${system}.ghc_9_14_2.variants.nativeBignum`. Evaluate the
package's `variants` attribute to list the profiles available for that version.

```sh
nix eval --json .#ghc_9_14_2.variants --apply builtins.attrNames
```

To list what is available:

```sh
nix eval --raw github:trayanr/tvp#packages.x86_64-linux \
  --apply 'p: builtins.concatStringsSep "\n" (builtins.attrNames p)'
```

or `nix flake show github:trayanr/tvp` for the full output tree.

To see which TVP packages your project's dev shell selects, or preview a TVP
input update, use the [downstream TVP commands](tools/README.md#downstream-tvp-selections).

## Read and edit a package

Inspect the build in execution order, show one command with its inputs, or
compare releases that use the same builder.

```sh
tvp steps ruby_2_7_0
tvp steps ruby_2_7_0 ruby.configure
tvp dependencies mpfr --by-builder
tvp dependencies mpfr_3_1_6 --details
tvp files mpfr_4_2_2
```

All these commands accept `--json`. A file listing reports unavailable outputs
and exits with status 1 when the package is missing or only partly installed.
It never requests a build.

Use the same step names in your flake. For example, this keeps Ruby's cached
compilation artifact and changes how the final output is prepared.

```nix
let
  ruby = tvp.packages.${system}.ruby_2_7_0;
  inherit (tvp.lib) steps;
in
ruby.editSteps (steps.disable "output.strip")
```

For a recipe option, use an override such as
`tvp.packages.${system}.jansson_2_15_1.override { static = false; }`.
See [customization](lib/NATIVE-RECIPES.md#customization) for inspecting,
combining and validating edits.

## Dependency inventory

To inspect evaluated dependency choices across the catalogue:

```sh
nix run .#dependencies
nix run .#dependencies -- --json > dependencies.json
nix run .#dependencies -- --kind exact --scope ordinary --details
nix run .#dependencies -- --flake 'github:trayanr/tvp/REVISION' --system x86_64-linux --json
nix run .#dependencies -- --json --compare dependencies.json
```

For a focused build dependency tree, with shared dependencies shown once:

```sh
nix run .#tvp -- dependencies --tree nodejs_22_13_0
nix run .#dependencies -- --tree nodejs_22_13_0
nix run .#dependencies -- --tree nodejs_22_13_0 --depth 3
nix run .#dependencies -- --recursive nodejs_22_13_0 --json > node-graph.json
```

These select the root before evaluating recipes. The tree describes transitive
build inputs, including construction tools; it is not the installed runtime
closure. See [dependency queries](tools/dependencies/README.md) for root groups,
JSON formats and dependency-chain explanations.

The public `tvp dependencies` command defaults to the TVP revision providing the
CLI and works outside a TVP checkout. Use `--flake` to query a different TVP
source. Other catalogue-maintenance tools remain separate flake apps.

The report separates per-release edges from shared definition choices, requested
selectors, and resolved releases. Bootstrap construction, matched SDK artifacts,
broken releases, and borrowed infrastructure have separate scopes.

> **Note:** TVP packages end-of-life software. It preserves and tests old versions; it
> does **not** provide security support. Availability is not a statement that something
> is safe to deploy.

## Contributing

The [Ruby project helpers](pkgs/runtimes/ruby/gems/README.md) build locked gem
environments and application packages with a selected TVP Ruby and Bundler.

Start with the [package authoring model](lib/NATIVE-RECIPES.md) for the agreed
MPFR layout, version tables, builders, customization and test attachment.
The [rollout record](lib/AUTHORING-MIGRATION.md) describes the completed ordinary
package-authoring migration and the remaining bootstrap and runtime qualification work.
[STRUCTURE.md](STRUCTURE.md) describes the repository layout and the conventions a change
is expected to follow — where a package lives, how builders are named and forked, how
version tables and aliases work, and how tests are written.
