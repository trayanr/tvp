# GHC 6.2.2 target base construction library

This separate construction family compiles the complete 147-module target
`libraries/base` from the official GHC6.2.2 source bundle. Its compiler is the
source-built MicroHs-hosted `ghc-bootstrap_6_2_2`; its target ABI is the separately
qualified vanilla unregisterised `ghc-rts-bootstrap_6_2_2` with GMP6.1.2. It is the
next construction stage for #491 and ShellCheck #473. A native GHC compiler and
its fixed-point rebuild remain separate work.

The complete era builder adapts Andrea Bedini's
[ghc-bootstrap target base procedure](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/base.nix),
including the original module order and post-HSC order. The reference archive is
pinned at `5ae701d7bc208637aee225dfd11d606718cf218c`, SHA256
`1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa`.
Its Nix expressions are retained for attribution, without evaluating them or
importing Nixpkgs. [Attribution and licensing](../../../bootstrap/haskell/README.md)
remain in the tree and installed output. The official GHC source SHA256 is
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.

The reference's static pre-HSC order contains143 modules. Moving its three
post-HSC importers after the four generated modules, using the reference's
`after-hsc2hs.txt`, produces all147 unique modules. No Python implementation or
copied upstream order generator is needed. The order remains the complete module
inventory. GHC's own CPP-aware `-M` scan supplies the actual interface and boot
dependencies to Make. The historical scan omits implicit Prelude imports;
the recipe adds that edge unless the source disables it, following the pinned
reference's `base_deps` rule. Make schedules independent modules with up to eight
hosted compilers, bounded by `NIX_BUILD_CORES`. Every other module also waits for
`GHC.Base`: the compiler's `RnEnv.ubiquitousNames` loads its string helpers and
types even when implicit Prelude imports are disabled. This implicit compiler
dependency is absent from the explicit-import scan. Make first builds
`GHC.Float` and its prerequisite closure, then the remaining modules. Both
invocations use the same parallel budget. This core phase supplies `Integer`
and `Double` before the renamer's implicit numeric-defaulting dependencies
can request them; early core modules retain their original `default ()`
declarations. Each module has separate temporary
files and logs; dependants start only after compilation and `--show-iface` both
succeed. Per-module elapsed times and the generated dependency Makefile are
retained with the installed build evidence. Independent emitted-C, cbits and
foreign-stub compilation also uses Make with `NIX_BUILD_CORES`. Compilation
retains the same optimizer settings throughout, without worker-dependent
fallbacks.

Shipped `.hi`, `.hc`, objects, primitive wrappers and HSC outputs are removed.
`genprimopcode_6_2_2` regenerates `GHC.PrimopWrappers` from the original
`primops.txt.pp`, preprocessed with declared `cpphs_1_20_9` and measured target
headers. The complete historical `hsc2hs_0_65` regenerates `System.CPUTime`,
`System.Time`, `System.Posix.Signals` and `Text.Regex.Posix`. Explicit compiler,
linker and template options select the target RTS headers and bypass hsc2hs's
MicroHs-host defaults. GHC6.2.2's actual numeric preprocessor macro is602: the
original version rules omit the patchlevel.

| Interface or feature | Vanilla construction profile |
| --- | --- |
| Haskell98, arrays, collections, parser and pretty-print modules | All original base modules |
| Integer arithmetic | Actual target RTS and GMP6.1.2 headers/library |
| Files, directories, environment, handles and process execution | Original Haskell and native cbits |
| `System.system` command shell | Declared TVP Bash executable, invoked with the original POSIX `sh` argv0 |
| Exceptions, weak pointers and stable pointers | Original base/RTS interfaces |
| Concurrency and MVars | Original green-thread scheduler; freshly emitted `Control.Concurrent` stub |
| POSIX signals, CPU/calendar time, POSIX regular expressions | Original HSC modules and configured Linux libc integrations |
| Interfaces and native archives | Genuine `.hi`, `.hc`,147 module objects, stub, `libHSbase.a` and `libHSbase_cbits.a` |
| Bundled regex implementation | Upstream Linux procedure selects the declared libc POSIX implementation |
| ILX and Windows console cbits | Different backend/platform; excluded by the original Makefiles |
| Profiling, threaded, debug, ticky, PVM and GranSim ways | Separate compatible compiler/RTS profiles remain outstanding on #491 |
| GHCi, Template Haskell and native GHC fixed point | Require later construction stages; remain outstanding on #491 |

The installed topdir is `lib/ghc-base-bootstrap`. Its real `package.conf`
registers base and the declared target RTS, including the actual GMP provider and
the32 RTS-to-base roots from the original `ghc/rts/package.conf.in`. The same
roots are installed as one GCC link option per line in
`share/ghc-base-bootstrap/rts-link-options.txt`. Consumers select this topdir with
`ghc-bootstrap -B... -C`; native C compilation and linking use the declared target
compiler and archives. This stage does not claim a native GHC installation.

Configured public headers come from the qualified RTS. The original bundle's
private `RtsUtils.h` supplies the cbits internal declaration, as in the original
build. Source/reference/configuration inventories, generated primitive input,
complete base sources and generated interfaces/C/objects are installed with the
licenses. Compilation and installation precede the artifact split; final output
copying and path auditing follow it. Automatic installed consumers exercise the
final package. Local validation is source-only or evaluation-only.

The original `cbits/system.c` calls `execl("/bin/sh", "sh", "-c", ...)`.
Before native compilation, this exact source literal is bound to the declared
runtime Bash path, with assertions that it occurs once and is fully replaced.
The original `System.Cmd` Haskell implementation, C fork/wait behavior, argv0
and exit-status mapping remain intact. The raw source inventory precedes this
binding; the configured inventory records the bound source. Installed checks
inspect that source and the actual `system.o` archive member, then exercise
successful and nonzero commands, quoted file output, the executed shell path
and its `sh` argv0 with an empty child search path. The existing base checks and
all147 modules remain in place.

Release discovery is registered at the official GHC source index. A discovered
release requires its own compatible compiler/runtime qualification and a complete
versioned builder when its source procedure changes.
