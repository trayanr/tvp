# Reading and editing Ruby builds

The [Ruby family](default.nix) selects [build-4.0.nix](build-4.0.nix) for
Ruby 4.0.6. Its `variants.build-steps` profile uses the same procedure with a
different compiler base. See the [recipe guide](../../../lib/NATIVE-RECIPES.md)
for the shared builder API.

## Inspect a command

List the steps, then inspect one by name.

```sh
tvp steps ruby_4_0_6
tvp steps ruby_4_0_6 ruby.relocate
```

With `tvp` as a flake input, `tvp.lib.steps.names ruby.buildSteps` lists the
same names. Use `(tvp.lib.steps.get "ruby.relocate" ruby.buildSteps).run` to
read the command in Nix.

## Edit the build

Ruby prepares the source, configures, compiles and installs before
`ruby.finalize`. After the split it copies the artifact, relocates compiled
load paths with the [Ruby finalizer](owned/finalize.py), repairs launchers
and ELF lookup, compresses manuals and checks paths.

This example checks the executable after relocation. The edit reuses the
compilation artifact.

```nix
let
  packages = tvp.packages.x86_64-linux;
  ruby = packages.ruby_4_0_6;
in
ruby.editSteps (tvp.lib.steps.insertAfter "ruby.relocate" [
  {
    name = "local.verify-ruby";
    run = ''test -x "$out/bin/ruby"'';
  }
])
```

Use `ruby.override { zlib = packages.zlib_1_3_1; }` to replace a build input.
Overrides replay existing edits. Disabling both YJIT and ZJIT removes Rust
from the active tools and dependency declarations.

Use `.editRuntime` to change the ELF lookup providers `openssl`, `zlib`,
`libyaml` or `libffi`. Ruby derives `runtime.libraries` from these fields.
Changing lookup paths does not relink extensions or check ABI compatibility.
The edited interpreter also provides [`ruby.bundlerEnv`](gems/README.md).

## Check the result

Catalogue CI runs [installed tests](tests/default.nix) against the final
interpreter. The separate [`upstream-basic` test](tests/upstream.nix) runs
Ruby's bootstrap test runner against the same interpreter. It belongs to
the opt-in upstream scope and covers the bounded `test-basic` checks.
Setting `doCheck = false` omits this test. See the [testing policy](../../../TESTING.md)
for selecting individual checks.
