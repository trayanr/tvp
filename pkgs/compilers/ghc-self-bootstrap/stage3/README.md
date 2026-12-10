# Native GHC 6.2.2 self-rebuild

This separate construction family rebuilds all220 original GHC6.2.2 compiler
modules with the qualified native GHC6.2.2 stage2 compiler. It produces the
native stage3 compiler, using the matching complete base and Haskell98
libraries, vanilla unregisterised RTS and GMP6.1.2 throughout.

The complete era builder adapts Andrea Bedini's
[native stage procedure](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/native.nix)
and its underlying
[compiler procedure](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/stage2.nix).
Reference revision `5ae701d7bc208637aee225dfd11d606718cf218c` has archive SHA256
`1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa`.
The official GHC6.2.2 source archive has SHA256
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
[Author attribution and licensing](../../../bootstrap/haskell/README.md)
remain in the tree and installed output. The recipe imports no Nixpkgs code.

Compilation starts with the official source bundle and removes shipped
interfaces, emitted C, objects, generated parsers/lexer and primitive includes.
Happy1.19.5, Alex2.1, cpphs1.20.9 and GenPrimOpCode regenerate the authored
inputs using declared providers and qualified target headers. Happy's target
syntax adaptation remains necessary for GHC6.2.2. The native compiler reads
the original Latin1 Ctype comments directly. The measured Config comes from
the native provider, with the actual6.2.2 booter, declared C compiler and
installed layout rebound explicitly.

The reference's broad235-module order is filtered against the original native
compiler's220-module source set. Generated Config is prepended and Constants
follows FastString to account for the import hidden in HsVersions.h. Original
per-module compiler flags remain explicit, including Parser's `-Onot`.
The compiler's CPP-aware `-M` mode generates the Make dependencies, retaining
the authored SOURCE boot interfaces. Independent modules run with at most
eight compiler processes, capped by a smaller positive `NIX_BUILD_CORES`.
Each module has its own temporary directory and log, and its dependents wait
for compilation and actual `--show-iface` decoding to succeed. Emitted C and
the two original compiler C helpers are compiled through Make and linked
against the declared target providers.

Native GHC's `+RTS -K50M -RTS` selects a50000000-byte maximum stack. This source
era's RTS uses decimal units; its interpretation differs from the earlier
MicroHs evaluator's entry count. Elapsed module times remain build-log data.

| Interface or feature | Construction scope |
| --- | --- |
| Native self-rebuild, batch compiler, optimizer and via-C backend | All220 original selected modules compiled by native GHC6.2.2 |
| Lexer, source/package/Core parsers and primitive metadata | All authored grammars and ten primitive includes regenerated |
| Interfaces and package metadata | Genuine original reader/writer and qualified base/Haskell98/RTS package records |
| Runtime and standard libraries | Matching native vanilla RTS, complete147-module base and30-module Haskell98 library |
| Target configuration | Qualified LP64 Linux headers, wrapping arithmetic, NO_REGS and mini-interpreter |
| Native-code backend | Original `mk/config.mk.in:236–243` restricts it to i386/SPARC/PowerPC, excluding this x86_64 target |
| GHCi and TemplateHaskell | Original RTS `Linker.c` rejects `EM_X86_64` and lacks its relocation cases; these require a compatible later source era |
| Profiling/threaded/debug/ticky/PVM/GranSim and Haddock | Compatible separate compiler/RTS/tool profiles remain outstanding on #491 |
| Fixed point and original configure installation | Stage4/stage5 comparison and the original build-system procedure remain outstanding on #491 |

A single native self-rebuild does not establish a compiler fixed point.
The reference strictly compares all220 stage5 emitted-C files with stage4;
earlier-stage differences are reported. This family does not claim that
comparison, byte-identical compiler binaries or the original configure/install
procedure. It preserves those as separate qualification work.

The final installed wrapper selects its own topdir and declared Coreutils.
Its executable lives under `libexec/ghc-self-bootstrap`; the support directory
retains original sources and emitted interfaces/C, with links to the matching
libraries and unlit helper. Native GHC is a build provider. Runtime providers
are the declared target libraries, C toolchain and wrapper tools.

Compilation and installation produce an artifact. Driver wrapping, RPATH
repair and runtime-path validation occur after the split, in the finalization
workspace. The shared three native installed checks apply independently to
this effective package: all220 interfaces/emitted C; a linked and executed
functional-dependency/CPP/Array/IORef consumer; and genuine interface exports
and type-error diagnostics. Source/reference/configuration/generated-input
inventories, module order and upstream licenses remain installed. Official
GHC release discovery is configured; each later source era needs its own
procedure qualification.
