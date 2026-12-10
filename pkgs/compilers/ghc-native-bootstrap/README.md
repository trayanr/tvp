# Native GHC 6.2.2 construction compiler

This separate family builds the original GHC6.2.2 compiler into a native
vanilla unregisterised executable. The qualified hosted GHC compiles all220
selected original modules through genuine target base/Haskell98 interfaces;
the declared C compiler then builds their emitted C and the two original
compiler C helpers, linking the actual native RTS and GMP6.1.2.

The complete era builder adapts Andrea Bedini's
[native stage2 procedure](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/stage2.nix).
Reference revision `5ae701d7bc208637aee225dfd11d606718cf218c` has archive SHA256
`1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa`.
The official GHC6.2.2 source archive has SHA256
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
[Author attribution and licensing](../../../bootstrap/haskell/README.md) remain
in the tree and installed output. No Nixpkgs expression is imported.

The source is the original compiler, not the MicroHs-adapted compiler tree.
Original authored boot interfaces remain. Shipped parser/lexer outputs,
primitive metadata, interfaces, C and objects are removed. Happy1.19.5
regenerates the three grammars using the reference's target-syntax adaptation;
Alex2.1 regenerates the packed GHC lexer from Lexer.x. GenPrimOpCode regenerates
all ten primitive metadata includes from cpphs-preprocessed declarations and
qualified target headers. Only the measured Config constants are reused from
the hosted compiler, rebinding the actual6.2.2 booter and installed layout while
preserving target facts and declared tools. The pinned comment-only Ctype patch
makes the original Latin1 table comments readable by the hosted UTF-8 reader.

The reference's broad235-module order is filtered against the original native
compiler's220-module source set. Generated Config is prepended and Constants
follows FastString to account for the import hidden in HsVersions.h. Original
per-module compiler flags remain explicit. Parser's original `-Onot` boundary
is retained; historical resource-driven optimizer retries, seeded fallback
flags, timeouts and unsupported MicroHs RTS switches are not copied.
The original hosted driver's `-M` mode generates CPP-aware Make prerequisites,
including imports hidden in HsVersions.h and the authored SOURCE boot
interfaces. Make compiles independent Haskell modules with at most eight jobs,
capped by `NIX_BUILD_CORES` when its budget is smaller. Each module has its own
temporary directory and log; dependent modules wait for both compilation and
interface decoding to succeed. No custom dependency scanner or scheduler is
maintained. Independent C objects use Make with `NIX_BUILD_CORES`.

Hosted compilation and interface decoding select MicroHs's documented
`+RTS -K50M -RTS` stack budget, as the reference compiler-module procedure does.
This is 50 million evaluator-stack entries (400 MB on this target), replacing
the fixed default of 300,000 entries. The option is consumed by the MicroHs
runtime before the GHC driver sees its arguments; the separately rejected bare
GHC `-H` and `-Rghc-timing` flags are different interfaces. Each module's elapsed
compilation/interface-decoding seconds are printed to the build log, without
embedding timing data in the installed artifact.

| Interface or feature | Construction scope |
| --- | --- |
| Batch compiler, optimizer and via-C backend | All220 original selected modules compiled to native code |
| Haskell lexer, source/package/Core parsers | All four authored grammars regenerated with real declared tools |
| Interfaces and package metadata | Original reader/writer and qualified base/Haskell98/RTS package records |
| Runtime and standard libraries | Actual native vanilla RTS, complete147-module base and30-module Haskell98 library |
| Target configuration | Qualified LP64 Linux headers, wrapping arithmetic, NO_REGS and mini-interpreter |
| Native-code backend | Original `mk/config.mk.in:236–243` restricts it to i386/SPARC/PowerPC, excluding this x86_64 target |
| GHCi and TemplateHaskell | Original RTS `Linker.c` rejects `EM_X86_64` and has no x86_64 relocation cases; GHCi and dependent TemplateHaskell require a compatible later source era |
| Profiling/threaded/debug/ticky/PVM/GranSim and Haddock | Require separate compatible compiler/RTS/tool profiles; remain outstanding on #491 |
| Self rebuild/fixed point and original configure installation | Subsequent stages; this family does not claim them |

The final installed `bin/ghc` selects its own truthful topdir with `-B` and
prepends declared Coreutils for the original driver's `touch` lookup, retaining
the user's PATH for explicit external-tool overrides. GCC, CPP, assembler,
linker and copy/Perl commands come from the qualified declared Config paths. The
native executable lives under `libexec/ghc-native-bootstrap`; original compiler
sources and emitted interfaces/C remain under its support directory. The
topdir refers to genuine declared libraries and unlit, without missing mangler
or split-script placeholders. Focused installed checks qualify the native
compiler's interface and via-C consumers; full driver/install qualification
belongs to the later original-build-system stage.

Compilation and installation produce an artifact. Driver wrapping, RPATH
repair and relocatable-aware runtime-path validation occur after the split.
Original source/reference/configuration/generated-input inventories, module
order and licenses are installed. Release discovery uses the official GHC
index; other source eras and ABIs require their own procedure qualification.
