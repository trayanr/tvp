# Reading and editing JSON-C 0.19

Use `tvp steps` to see the ordered plan or inspect one command in detail.

```sh
tvp steps json-c_0_19
tvp steps json-c_0_19 json-c.configure
```

The [builder](build-0.19-native.nix) declares the steps in execution order.
To log a message after compilation, insert a step by name.

```nix
let
  package = tvp.packages.${system}.json-c_0_19;
in
package.editSteps (tvp.lib.steps.insertAfter "json-c.build" [
  {
    name = "local.log";
    run = "echo built >&2";
  }
])
```

Use `.override` for package arguments and `.edit` for specification fields such as
`cmakeOptions.cmakeFlags` or `cmakeOptions.buildDirectory`. Argument overrides replay
your edits. Each named command gets a fresh shell and temporary directory.

## Building the package

1. Unpack the source and apply any production patches. The default patch fixes
   a test fixture, so the default production plan skips `source.patch`.
2. Run `json-c.configure`, `json-c.build` and `json-c.install`. CMake uses Unix
   Makefiles, the selected GNU Make, Release mode, `lib` and `-DBUILD_TESTING=OFF`.
3. Write the source epoch to `nix-support/source-date-epoch` and save the build
   tree in the compilation artifact for upstream tests.
4. At `json-c.finalize`, start a fresh workspace, copy the artifact and remove
   the saved build tree. Relocate pkg-config paths, strip the shared library and
   static archive, set RPATHs, publish the development interface and check
   symlinks and runtime paths.

Edits after the split reuse the compilation artifact. Use `.editRuntime` to
change `runtime.libraries` or `runtime.dlopenDirectories` for ELF lookup.
The finished package provides headers, shared and static libraries, pkg-config
metadata and relative CMake exports. It does not install the `json_parse` CLI.

## Running tests

`package.tests.upstream` restores the saved build tree in its own workspace,
prepares the test scripts to use the selected shell and applies the POSIX byte
fixture patch. It reconfigures CMake with `-DBUILD_TESTING=ON`, builds the tests
and runs CTest with `cmakeOptions.checkFlags`.

`package.override { doCheck = false; }` removes the upstream test and preserves
the compilation artifact and final package. Installed C, pkg-config and CMake
consumer tests exercise the finished output separately.

The `package.variants.build-steps` tool profile uses the same builder. Both
profiles target native x86_64 Linux.
