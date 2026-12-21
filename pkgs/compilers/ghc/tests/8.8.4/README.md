# GHC 8.8.4 installed-check source audit

This source era owns a complete test factory and fixtures. The qualified 8.0.2
and earlier suites are unchanged. `interfaces`, `consumers` and `tooling` remain
three focused installed suites. Compiler and runtime commands have 120-second
limits; the actual LLVM backend compilation has a 300-second limit. These
checks do not invoke the upstream regression suite.

The audit uses the official `ghc-8.8.4-src.tar.xz`, SHA256
`f0505e38b2235ff9f1090b51f44d6c8efd371068e5a6bb42a2a6d8b67b5ffc2d`,
and the exact optional `parallel` revision named by this release's gitlink.

| Source interface or option | Package behavior | Installed evidence |
| --- | --- | --- |
| `mk/config.mk.in`, `mk/ways.mk`, `compiler/main/DynFlags.hs` | Registered C/NCG/LLVM and separately selectable unregisterised C/LLVM; static, dynamic, profiled and combined compiler hosts; GMP/simple Integer ABIs | All 16 ABI/host profiles run the same suites; actual archives, interfaces, DSOs, compiler dependencies and target settings are inspected |
| `mk/ways.mk` | All 18 RTS ways and four library ways `v`, `p`, `dyn`, `p_dyn` | Artifact inspection plus 19 concrete consumer modes, including threaded/debug/profiling/eventlog combinations and ticky counters |
| `mk/config.mk.in`, `rts/RtsFlags.c` | Registered SMP; unregisterised threaded RTS with NOSMP | Registered consumers execute with both one and two capabilities; NOSMP consumers omit the unsupported entire `-N` option |
| `SplitSections`/`SplitObjs` | GNU-ld source default uses split sections with both registered and unregisterised targets; separately selectable split-object profiles preserve the incompatible alternative | Real NCG/LLVM objects must contain per-function sections or pass through the installed splitter; both execute to 42; unregisterised targets retain separate generated-C assertions |
| `libraries/*/*.cabal`, `ghc-boot/GHC/PackageDb.hs` | Exact 34-package inventory, including new core `ghc-compact`, `ghc-heap`, `libiserv`, `mtl`, `parsec`, `text`, and core STM | Exact versions; two database views round-trip with component IDs, instantiated modules, reexports and separate dynamic library directories; compiler API consumer |
| Bundled `mtl`, `parsec`, `text`; optional exact `parallel` gitlink | Native monad-state class, complete parsing, Unicode text and parallel strategies | Real state updates, accepted/rejected input, UTF8 round-trip and parallel evaluation in every runtime mode, alongside STM retry/orElse/rollback/handoff |
| `GHC.Compact`, `GHC.Exts.Heap` | Public compact-region and heap inspection APIs | Region contents, membership, allocation, extension and GC survival; constructor metadata and payload inspection under all four library ABIs in every compiler profile |
| `compiler/ghci/GHCi.hs`, `iserv/ghc.mk` | Local external interpreter in every host profile, selecting vanilla, profiled, dynamic or profiled-dynamic iserv | Real TH home-module loading, IO splices and bytecode in all four library ways; verbose output identifies the actual helper; live local constructors survive GC |
| `libraries/ghci`, `compiler/ghci/ByteCodeLink.hs` | Profiling layouts and p_dyn helper agree with the actual helper/RTS ABI | Static helper RTS exports, profiled helper base/RTS DSO imports, local-constructor/GC execution and positive type/constructor-selected interpreted heap census |
| `docs/users_guide/ghci.rst` external-interpreter section | GHCi, TH and profiling/dynamic interpretation are supported; upstream excludes external breakpoints and single stepping | Ordinary hosts run genuine internal debugger breakpoint/stop/continue assertions; profiled hosts use external interpretation; the GHC API preserves its local-HValue constraint |
| LLVM 7.1 source contract | Declared LLVM 7.1.0 optimizer and code generator | Compile and run actual Haskell through selected `opt` and `llc`; require their paths in verbose output and inspect retained LLVM IR |
| Authored compiler/Cmm/parser, genprimopcode, HPC and Cabal field grammars | Four Alex 3.2.5 and four Happy 1.19.12 generated products | Strict installed shipped/regenerated comparisons, normalizing only blank lines and source-location directives; exactly eight products |
| `rts/eventlog/EventLog.c`, `includes/rts/EventLogFormat.h` | Scheduling, capability and forced-GC events | Parse all payloads and the end marker; require current capability/thread/GC events and exact capability count |
| `rts/RtsFlags.c`, `rts/package.conf.in` | Declared native NUMA integration | RTS metadata names libnuma/provider, threaded DSO imports `libnuma.so.1`, and a threaded real consumer runs with `--numa=1` |
| Bundled libffi `3.99999+git20171002+77e130c` | Its libtool `8:0:1` contract gives SONAME 7 | Installed `libffi.so.7`, RTS DT_NEEDED and actual callbacks under vanilla and combined profiling/dynamic ABIs |
| Terminfo/Haskeline, base/process/unix | Declared ncurses and shell providers | UTF8/terminal input, metadata, explicit and library-selected shell, fork/exec/wait and subprocess behavior |
| `GHC.ExecutionStack` and optional libdw/BFD interfaces | Public stack traces and debug-symbol support follow actual selected providers | Compiler info and compiled stack trace agree; enabled BFD profiles perform real symbol lookup |
| Cabal 3, hsc2hs, ghctags and HPC | Installed developer APIs/tools | Cabal pretty printer and generated-script quoting/environment/cwd/input; actual C constants, tags with explicit/automatic topdir and measured coverage |
| Haddock 2.23 | HTML, native hyperlinked source, Hoogle, quick jump and interface output | Rendered documented declarations, direct HTML `details` instance anchors and reexport anchors; actual source HTML/assets, Hoogle signature, quick-jump index/assets and serialized interface |

`T15723A/B` preserve the small upstream #15723 regression modules (BSD license).
The profiled dynamic compile checks NCG GOT relocations for external cost
centres, direct relocations for local ones, and the actual shared-object link.
The unregisterised C backend retains compilation and linkage without imposing
NCG instruction choices. Source comparisons and meaningful execution assertions
remain strict; declarations or successful version commands alone do not
qualify an installed interface.

This source tree does not bundle the old `hoopl`, `random`, `primitive`, `vector`
or DPH extras. Their older-source-era tests are not copied as new prerequisites.
STM is core in 8.8.4 and remains enabled. The exact optional `parallel` source
is the extra compatible package selected by this release.

Outstanding integrations remain actionable package work:

| Affected scope | Verified prerequisite or constraint |
| --- | --- |
| Optional remote `libiserv` `network` flag | Requires `network >=2.6 && <2.7`, absent from TVP; [#612](https://github.com/trayanr/tvp/issues/612). The four local iserv ways remain enabled and checked |
| DWARF unwinding (`GhcRtsWithLibdw`) | Native elfutils/libdw, [#608](https://github.com/trayanr/tvp/issues/608); nullable declared provider and conditional installed behavior |
| Rendered HTML/man user manual | Native Sphinx, [#606](https://github.com/trayanr/tvp/issues/606) |
| Rendered PDF user manual | Sphinx plus XeLaTeX/makeindex, [#516](https://github.com/trayanr/tvp/issues/516) |
| Legacy `HSCOLOUR_SRCS` build route | Native HsColour, [#582](https://github.com/trayanr/tvp/issues/582). Haddock's built-in `--hyperlinked-source` works independently and is enabled/checked |

Split sections are implemented by the NCG and LLVM emitters. The via-C emitter
accepts the flag but does not implement per-function section emission;
unregisterised profiles qualify the actual feature through LLVM and retain
separate default-C execution and generated-source checks.

PAPI has no active runtime/configuration option in this source era. DTrace's
source/platform guard excludes the supported Linux target. The source defines
no `debug_p_dyn` RTS way, so that host supports ordinary combined execution and
keeps assertions without claiming a nonexistent debug/combined RTS variant.

Source inspection, Nix evaluation and shell syntax checks establish only the
shape of the tests. Passing installed results must come from normal automatic
CI for the exact submitted package and test derivations.
