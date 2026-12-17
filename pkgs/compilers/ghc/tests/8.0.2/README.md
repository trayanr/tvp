# GHC 8.0.2 installed-check source audit

This source era has its own complete test factory. The 7.8.4 and earlier
factories and fixtures remain unchanged. `interfaces`, `consumers` and `tooling`
are the three installed suites; compiler and runtime commands have 120-second
limits, and the real LLVM backend compilation has a 300-second limit. These
checks do not invoke the upstream regression suite.

The audit uses the official `ghc-8.0.2-src.tar.xz`, SHA256
`11625453e1d0686b3fa6739988f70ecac836cadc30b9f0c8b49ef9091d6118b1`,
and the exact optional repositories named by that release's gitlinks.

| Source interface or option | Supported package behavior | Installed evidence |
| --- | --- | --- |
| `mk/config.mk.in`, `mk/ways.mk`, `compiler/main/DynFlags.hs` | Registered C/NCG/LLVM and separately selectable unregisterised C/LLVM; static/dynamic/profiled/combined compiler hosts; GMP/simple Integer ABIs | Every public profile runs the same suites; backend code runs to 42, actual archives/interfaces/DSOs and compiler dependencies are inspected |
| `mk/ways.mk` | All 18 defined RTS ways and four library ways `v`, `p`, `dyn`, `p_dyn` | Artifact inspection plus 19 concrete consumer modes, including threaded/debug/profiling/eventlog combinations and ticky counters |
| `mk/config.mk.in:195`, `rts/RtsFlags.c` | Registered SMP; unregisterised threaded RTS with NOSMP | Registered consumers execute with both one and two capabilities; NOSMP consumers omit the unsupported entire `-N` option |
| `libraries/*/*.cabal`, `ghc-boot/GHC/PackageDb.hs` | Exact boot libraries and public compiler API; the old `bin-package-db`, `haskell98`, `haskell2010`, `old-time` and `old-locale` packages are absent from this release | Exact 32-package inventory; two independent serialized database views round-trip through `ghc-boot`; library and compiler consumers |
| Exact release `parallel`, `stm`, `random`, `primitive`, `vector` gitlinks | All five compatible extras; vector bounds, unsafe and internal checking enabled | Real parallel strategies, STM transactions/handoff, random, mutable/frozen byte arrays and all four vector representations in every runtime mode |
| `compiler/ghci/GHCi.hs:437`, `iserv/ghc.mk` | External interpreter in every host profile, selecting separate vanilla, profiled, dynamic or profiled-dynamic iserv | Real TH home-module loading and IO splices in all four target library ways; verbose output identifies the actual helper; interpreted local constructors survive GC |
| `compiler/main/DynFlags.hs:1614`, `compiler/ghci/Linker.hs` | Combined profiling/dynamic external interpretation uses its own p_dyn helper and profiled dynamic libraries | The `-prof -dynamic` TH and bytecode cases exercise the repaired package/home-module loader path, rather than waiving it |
| `libraries/ghci/GHCi/InfoTable.hsc`, `compiler/ghci/ByteCodeLink.hs` | Allocation, payload/descriptor offsets and returned TNTC pointers use the helper's actual `rts_isProfiled` layout; profiling descriptors remain valid | `Bytecode.hs` constructs local data and `Maybe`, forces GC, and checks 42 in every interpreter way; the older 7.8 profiling exclusion is not carried forward |
| `docs/users_guide/ghci.rst`, external-interpreter section | GHCi, TH, annotations and profiling/dynamic interpretation are supported; upstream explicitly excludes external breakpoints and single stepping | Ordinary compiler hosts run genuine internal debugger break/stop/continue assertions; profiled hosts use the external interpreter. No fabricated external-debugger failure is asserted |
| `compiler/ghci/GHCi.hs` `wormholeRef`, `InteractiveEval.hs` | A remote `HValue` cannot be returned as a local value by `dynCompileExpr` | The installed GHC API must reject the real operation with its specific `-fno-external-interpreter` diagnostic |
| `configure.ac` LLVM 3.7 contract | Declared LLVM 3.7.1 optimizer and code generator | Compile and run Haskell through actual `opt` and `llc`; require their selected paths in verbose output and inspect retained LLVM IR |
| Authored compiler/cmm/parser, genprimopcode and HPC grammars | Three Alex 3.1.3 and four Happy 1.19.5 generated products | Strict installed shipped/regenerated comparisons, normalizing only blank lines and source-location directives; exactly seven products |
| `rts/eventlog/EventLog.c`, `includes/rts/EventLogFormat.h` | Scheduling, capability and forced-GC events; obsolete `STARTUP` 17 is no longer emitted | Parse all payloads and the end marker; require current capability/thread/GC events and exact capability count |
| `rts/Printer.c`, libffi 3.2.1, terminfo/Haskeline | Native BFD debug-symbol lookup, FFI callbacks, declared ncurses and shell providers | Real BFD lookup, vanilla/combined FFI callbacks, ELF/provider metadata, UTF8 and terminal input, fork/exec/wait and subprocess behavior |
| `libraries/base/GHC/ExecutionStack.hs` | New public stack-trace interface reflects actual optional libdw support | `--info` and a compiled `getStackTrace` consumer must agree; the absent-provider case returns `Nothing`, and an enabled provider must produce nonempty frames |
| Cabal, hsc2hs, ghctags, HPC, Haddock 2.17.3 | Installed developer tools and documentation APIs | Shell script quoting/environment/cwd/input, actual C constants, tags with explicit/automatic topdir, measured coverage and rendered HTML with instance/reexport anchors |

CI529 exposed two distinct external-interpreter defects. The static vanilla
and profiling helpers now export RTS definitions using upstream's ELF flags;
the interfaces suite requires `stg_thawArrayzh` in their dynamic symbol tables.
The existing four-way TH matrix exercises real profiling-dynamic DSO loading.
The unchanged local-constructor/GC fixture catches the profiled no-TNTC layout
corruption that previously produced an interpreter “Out of memory” message
without a worker OOM kill. The runtime table layout and helper-side pointer
repair adapts upstream's later implementation without adding ghc-heap.
`InterpretedHeap.hs` also keeps a local constructor live through `performGC`
with `-i0` (census every GC). Its heap profile must contain positive bytes for
`InterpretedPacket` while filtering by both that type and `InterpretedBox`
constructor, preserving the profiler's source-level selector semantics. Both
profiling target ways run this check. CI530 additionally requires the combined
helper to link profiled base and threaded RTS DSOs, keeping compiled `print`,
explicit bytecode handles and TH providers on one shared base instance. All
existing stdout checks stay intact; preloading a second base into the static
helper is not a valid repair.

The consumers suite also retains the small `T15723A/B` modules from upstream
[GHC commit 95ec7c8](https://github.com/ghc/ghc/commit/95ec7c88c7223508db3ba91d6ab9e303d0b062ad)
(#15723). With profiling, dynamic linkage and optimization enabled, it checks
that NCG references to imported cost centres use GOT relocations while local
centres use PC-relative relocations, then links the resulting shared object.
The C backend retains the compile/link check without imposing NCG instruction
choices. Commands use the existing 120-second limit. This is a focused installed
regression, not an upstream suite run; the fixtures retain GHC's BSD license.

Normal GHC8.0.2 breakpoint stops report `Stopped in <declaration>, <span>`;
`Stopped at` belongs to history navigation. The internal debugger check requires
`Stopped in Debuggee.twice, Debuggee.hs:4:15-27`, activation of the breakpoint,
and successful continuation to stdout42. This preserves the actual stop and
resume behavior while using this source era's diagnostic text.

Outstanding supported integrations remain package work:

| Affected scope | Verified prerequisite or constraint |
| --- | --- |
| GHC 8.0.2 DWARF unwinding (`GhcRtsWithLibdw`) | `configure.ac` probes `dwfl_attach_state`; needs native elfutils/libdw, [#608](https://github.com/trayanr/tvp/issues/608). The provider is explicit and nullable |
| GHC 8.0.2 rendered HTML and man manuals | This release uses Sphinx, not the old DocBook route; native Sphinx is [#606](https://github.com/trayanr/tvp/issues/606) |
| GHC 8.0.2 rendered PDF manual | Requires Sphinx plus XeLaTeX/makeindex. [#516](https://github.com/trayanr/tvp/issues/516) must cover this source-era TeX interface, alongside its older documentation scope |
| GHC 8.0.2 source-colored Haddock pages | Requires native HsColour, [#582](https://github.com/trayanr/tvp/issues/582). Ordinary Haddock HTML remains enabled |
| GHC 8.0.2 optional DPH family | Exact gitlink `33eb2fb7e178c18f2afd0d537d791d021ff75231` still requires GHC 7.x, base 4.8, TH 2.10 and ghc-prim 0.3. GHC 8.0.2 owns base 4.9, TH 2.11 and ghc-prim 0.5. Eight backend libraries require a real compatibility port; the same source also contains an incompatible `dph-plugin`. Recorded on [#491](https://github.com/trayanr/tvp/issues/491); no bound-only substitution is accepted |

PAPI has no active runtime/configuration option in this source era. DTrace's
configuration condition admits Darwin/Apple and Solaris targets and excludes
the supported Linux target. The source defines no `debug_p_dyn` RTS way, so that compiler host keeps
assertions and supports ordinary combined profiling/dynamic execution without
claiming a nonexistent debug/combined RTS variant. These constraints do not
remove ordinary debug/profiling or threaded/debug/profiling coverage.

Source evaluation and shell syntax checks establish that all 16 profile cases
produce the three bounded suite scripts. Passing installed results must come
from normal automatic CI for the exact submitted package derivations; source
inspection does not qualify an unbuilt compiler or its tests.
