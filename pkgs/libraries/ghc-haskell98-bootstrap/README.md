# GHC 6.2.2 Haskell98 compatibility construction library

This separate family compiles all30 original `libraries/haskell98` compatibility
modules from the official GHC6.2.2 source bundle. The source-built hosted GHC
compiles them against the complete target base library, its qualified vanilla
unregisterised RTS and GMP6.1.2. It supplies the genuine legacy module interfaces
needed by the next native-compiler stage of #491 and ShellCheck #473; it does not
claim a native GHC compiler or fixed point.

The complete builder adapts Andrea Bedini's
[Haskell98 stage in ghc622/nix/stage2.nix](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/stage2.nix),
at reference revision `5ae701d7bc208637aee225dfd11d606718cf218c`, archive SHA256
`1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa`.
The official source archive SHA256 is
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
[Attribution and the reference license](../../../bootstrap/haskell/README.md)
remain in the tree and installed output. Reference recipes are retained as
provenance; no Nixpkgs expression is imported.

The original Makefile defines one Haskell package depending on base, without
additional runtime integrations or cbits. All30 authored facades remain intact:

| Interface | Coverage |
| --- | --- |
| Arrays, indexing, lists, optional values and monads | `Array`, `Ix`, `List`, `Maybe`, `Monad` |
| Numbers, character and bit operations | `Bits`, `Char`, `Complex`, `Int`, `Ratio`, `Word` |
| Files, handles, directories and system environment/commands | `IO`, `Directory`, `System` |
| CPU/calendar time, locale and random generators | `CPUTime`, `Time`, `Locale`, `Random` |
| Original legacy C, pointer, allocation and storage interfaces | All12 remaining original foreign/marshalling facades |
| Installed compiler/linker interface |30 real `.hi`, emitted `.hc`, native objects and `libHShaskell98.a` |
| Source documentation | Original sources, `prologue.txt`, Makefile and source package configuration |
| Generated Haddock API documentation for base and Haskell98 | Both original Makefiles declare Haddock documentation targets; later source-built Haddock/compiler tooling is required and remains outstanding on #491 |
| Profiling/threaded/debug/ticky/PVM/GranSim and GHCi/TemplateHaskell profiles | Require compatible later compiler/RTS tooling; outstanding on #491 |

The module order follows the reference's30-entry loop, with `Ix` before its
original `Array` importer. The builder compares that order's complete module set
with the official source files. Shipped interfaces, generated C and objects are
removed before compilation. Every compiled interface is decoded by the real
compiler. Each compiler invocation uses its module's own temporary directory;
independent C object compilation uses Make with `NIX_BUILD_CORES`. There are no
timeout/resource-dependent optimizer fallbacks or Python source transformations.

The installed topdir is `lib/ghc-haskell98-bootstrap`. It preserves the qualified
base/RTS package records and linker roots, recreates their declared provider
layout, and adds a real `haskell98` package record pointing to this output's
modules and archive. Consumers use `ghc-bootstrap -B... -package haskell98 -C`;
native C compilation/linking uses the selected target compiler and actual
Haskell98/base/RTS archives. No replacement Haskell implementation or fabricated
boot interface is installed.

Compilation and installation produce the artifact. Final output copying and
the existing relocatable-aware runtime-path audit follow the split. Installed
checks consume the final package. Sources, reference/configuration inventories,
the original reference procedure and both licenses are retained. Release
discovery uses the official GHC index; each different source-era layout and
target ABI requires its own compatible recipe qualification.
