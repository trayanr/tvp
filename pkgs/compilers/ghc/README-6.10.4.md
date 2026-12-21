# GHC 6.10.4 source-era installation

This independent builder adapts Andrea Bedini's `ghc610/default.nix` and
`common/regen-parsers.sh` procedure at revision
`5ae701d7bc208637aee225dfd11d606718cf218c`. Attribution and the reference BSD
license remain in `bootstrap/haskell` and installed provenance. The recipe uses
TVP's declared compilers, libraries and tools; no reference Nix expression or
Nixpkgs package set is imported.

| Official archive | SHA256 |
|---|---|
| `ghc-6.10.4-src.tar.bz2` | `d66a8e52572f4ff819fe5c4e34c6dd1e84a7763e25c3fadcc222453c0bd8534d` |
| `ghc-6.10.4-src-extralibs.tar.bz2` | `dcb7113104bfc2f864d7b6cf696a5192c817a3f93168e833b025ae4334b2c6df` |

The qualified registered GHC 6.6 constructs stage1. The release's original
Cabal/Make procedure then builds its target libraries and stage2 compiler.
Source-built native Happy 1.18.4 matches all eight shipped Happy parser headers;
qualified Alex 2.1 regenerates all four shipped lexers exactly after the
existing blank-line/line-pragma normalization. All twelve authored grammars
are restored and regenerated. Archived generated files are comparison data
only. The strict comparison requires exact, comparison-only deltas for the
qualified Happy EOF repair; no generator-version difference is silently waived.

## Installed profiles and features

| Selection | Compiler executable |
|---|---|
| `ghc_6_10_4` | Registered, threaded compiler |
| `packages.ghc_6_10_4.variants.profiledCompiler` | Registered, profiled nonthreaded compiler without the incompatible interpreter |

Upstream rejects a compiler executable that is both threaded and profiled
(`compiler/Makefile:27–28`). Both selections retain compatible target libraries
and RTS ways. Unlike GHC 6.6, this era supports threaded profiling for compiled
programs, limited to one capability: `rts/RtsFlags.c:1146–1150` explicitly
rejects profiling with `-N2` or higher. Installed checks retain threaded
profiling at `-N1`, assert that rejection, and keep `-N2` concurrency for
unprofiled threaded programs. Multi-capability profiling remains a source
compatibility limitation on #491. The default builder enables native/via-C code generation, GHCi, Template
Haskell, debugger support, SMP, profiling/debug and split objects. Ticky entry
counters remain available while the exact upstream allocation-counter stubs
remain documented limitations on #491.

The profiled compiler omits GHCi, Template Haskell execution and the debugger:
`compiler/ghci/ByteCodeItbls.lhs:322–396` constructs only normal info-table fields,
while `includes/InfoTables.h:288–290` adds profiling fields to its host RTS.
`compiler/ghci/Linker.lhs:274–278` also requires normal-way object code.
Those closures cannot safely load into the profiled compiler. The default
registered compiler retains the complete interpreter. The profiled compiler
retains its matching GHC API and bundled Haddock, which upstream builds with
executable profiling for that selection.

Core and compatible extra libraries include both Data Parallel Haskell
backends. Users select the installed backend by package name. The four built
helper libraries have target GHC 6.10 registrations; `ghc-mtl` stays hidden by
default because its compiler-private modules overlap public `mtl`.
GHCi uses bundled Haskeline/terminfo with declared ncurses and GNU libc iconv.
This release does not bundle the earlier Readline/X11/OpenGL/audio/ObjectIO
integrations. Its bundled libffi 3.0.8 is owned by the verified core archive.

Bundled Haddock 2.4.2 and ordinary library HTML generation are enabled. Small
installed interfaces, consumer and tooling checks exercise the actual target
APIs, runtime ways, FFI callbacks, compiler API, interpreter/debugger, HPC,
Haddock and source regeneration. Fork/execute/wait runs at one capability;
unprofiled threaded consumers also run at two capabilities, while threaded
profiling remains at one. This preserves the upstream `forkProcess`
restriction in `rts/Schedule.c` and the profiling limit in `rts/RtsFlags.c`.
Selector evacuation uses the two narrow fixes from official GHC 6.12.3;
debug assertions remain enabled, with a forced-GC regression for both
supported parallel and threaded-profiling configurations.

Compilation and original installation precede the artifact split. Finalization
binds installed command/data defaults, relocates package metadata and repairs
runtime paths before audits. Original library ordering remains explicit;
production commands take their concurrency budget from `NIX_BUILD_CORES`.

## Outstanding integrations and source restrictions

| Feature | Exact scope / tracking |
|---|---|
| PAPI RTS counters | Missing compatible PAPI provider: #581 |
| GTK2 runtime front panel | Missing `gtk+-2.0` provider: #579 |
| Hyperlinked source colouring | Missing HsColour provider: #582 |
| DocBook HTML/PDF/PS manuals | DTD/XSL/dblatex/TeX prerequisites: #515/#514/#516 |
| Profiled-compiler interpreter/TH/debugger | Normal/profiling closure ABI mismatch above; default registered interpreter remains enabled, #491 |
| Threaded profiling with multiple capabilities | Explicitly rejected under `PROFILING` in `rts/RtsFlags.c:1146–1150`; `-N1` remains enabled, #491 |
| Shared Haskell libraries | Explicitly labelled nonworking in `configure.ac:723–735`; source/runtime port remains #491 |
| Ticky allocation counters | Unimplemented source routines in `CgTicky.hs`; compatible entry counters remain enabled, #491 |
| Legacy GPH/PVM/GranSim | Separately distributed/obsolete driver and collector interfaces; exact source evidence on #491 |

Windows/.NET and Darwin-specific interfaces are outside this x86_64 GNU/Linux
source profile. Supported missing-provider integrations remain actionable work;
no build-cost or worker-capacity exclusion is used. GHC 6.10.4 production and its
profiles require their own normal automatic CI qualification.
