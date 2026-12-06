# Rust compiler bootstrap

This family installs the complete `rustc` and native
`rust-std-x86_64-unknown-linux-gnu` components from the official Rust distribution.
It remains an explicit binary bootstrap seed. The `blob` declaration records the
separate source-built compiler/bootstrap-chain requirement; owning installation
and finalization does not establish a source-built Rust toolchain.

## Release inputs and finalization

Rust 1.97.1 and 1.100.1 use the same component-install procedure. The upstream
installer runs before the artifact split. Host executables are adapted after the
split to declared TVP glibc, GCC runtime and zlib providers. Target archives,
metadata, shared standard library, compiler resources and host shared-library
bytes are preserved. Internal host-tool hardlinks are detached without losing
the distinct LLD driver basenames.

The 1.100.1 definition selects strict release-specific host validators: LLVM 23
library names, the exact rustc-driver name and linker script, and each upstream
host-library RPATH. These are input differences, not a new install procedure.
The retained 1.97.1 host validators and production identities remain unchanged.
Its explicit construction consumers continue using that retained provider.

## Feature and compatibility matrix

| Interface | Coverage |
| --- | --- |
| Compiler | Complete upstream stable compiler and bundled LLVM backend; no local compiler feature is disabled. Installed checks compile/run a program and a Rust 2024 fixture. |
| Native standard library | Complete host sysroot, including static archives, metadata, shared standard library and sanitizer runtime archives. The source archive determines the exact membership and bytes checked in both production stages. |
| Sanitizers | 1.100.1 adds `librustc-stable_rt.ubsan.a`; the complete component install retains it alongside the other shipped runtimes. Availability of an archive is not a claim that every unstable sanitizer option is enabled on stable Rust. |
| Rustdoc | The upstream documentation compiler and resources are installed. A focused check renders a public function's documentation. |
| Host tools | Rust's LLD drivers, objcopy, Wasm component linker and proc-macro server are retained. The installed host-tools check exercises their actual interfaces and linker discovery. |
| Debugger integration | Upstream GDB/LLDB/gdbgui launchers and pretty-printer resources are retained. The scripts explicitly select companion debuggers and shell tools from the caller's environment. TVP does not yet package those debugger backends; interactive debugger sessions are not qualified here. |
| Host ABI | Native x86_64 GNU/Linux distribution. 1.100.1 requires at most GLIBC 2.17, within declared TVP glibc 2.39. Host shared libraries retain their exact upstream RPATHs; declared runtime providers satisfy their dependencies. |
| Other targets and SDK components | The native standard-library component is included. Additional target sysroots, Cargo, Clippy, rustfmt, rust-analyzer CLI, source SDK and prebuilt HTML manuals are separate upstream components, not disabled compiler build options or a claim of complete cross-target SDK coverage. |

For 1.100.1 upstream removed `lldb_commands`; its LLDB launcher imports
`lldb_lookup.py` directly. The obsolete file is not restored. The installed
checks do not start a debugger or claim full upstream regression coverage.
