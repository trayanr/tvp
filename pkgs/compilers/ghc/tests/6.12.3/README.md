These are three focused suites against the installed GHC 6.12.3 output. They
are not the upstream testsuite. All scripts fix the C locale, UTC timezone,
terminal database and home directory, and clear ambient GHC/runtime paths.
Compilation and execution of these checks belongs to automatic catalogue CI.

Each runtime-way consumer has a 120-second execution limit with a five-second
termination grace period. Compilation keeps its normal Nix budget. The Unix
fork/exec/wait assertion remains enabled at `-N1`, with diagnostic phase markers;
a deadlock fails the check instead of leaving the catalogue running indefinitely.

Source contracts checked in the official GHC 6.12.3 source archive:

| Installed check | Source contract |
| --- | --- |
| Exact bundled package versions and the selected Integer ABI | `libraries/*/*.cabal`, `ghc.mk` package lists, `libraries/dph/ghc.mk`; the four compiler helpers are explicitly installed by the TVP builder. `ghc-binary` remains hidden as in upstream installation. |
| `package.conf.d`, package cache, library subdirectories, `template-hsc.h` | `ghc.mk` installation rules, `utils/ghc-pkg/Main.hs`, `utils/ghc-cabal/ghc-cabal.hs`, `utils/hsc2hs/ghc.mk`. |
| All static/shared RTS ways and vanilla/profiling/shared Haskell libraries | `mk/ways.mk`, `rules/way-prelims.mk`, `rts/ghc.mk`. In this era `-ticky` uses the debug RTS rather than a separate `t` archive. |
| GMP normal/profiling archive separation | `rules/cmm-suffix-rules.mk` must forward per-way suffixes to the compiler, so split Cmm fragments occupy different directories. The installed vanilla Integer archive must not import the profiling-only RTS symbol `CCCS`; the profiling archive must retain its profiling hooks. Existing runtime-way consumers exercise both ABIs. |
| Actual dynamic linking, without an ambient library path | `compiler/main/DriverPipeline.hs` dynamic package paths and RPATH; four supported dynamic RTS selections compile and run the same installed consumer. Integer-mantissa Float/Double encodings exercise the public RTS word encoders, backported from upstream `e20dfbcdaaa4c735d5adc235442716fc9597e4fd` for integer-simple. |
| Eventlog framing, capability count, thread creation/run and forced GC | `includes/rts/EventLogFormat.h` and `rts/eventlog/EventLog.c`. Scheduling events require `+RTS -ls` in this release. The source repair aligns the advertised thread-ID width with the writer and emits GC_START in the nonthreaded RTS. `Eventlog.hs` handles this release's separate STARTUP quirk: the advertised size is zero but the writer emits a 16-bit capability count. It consumes the complete file through the end marker and retains the scheduling/GC assertions. |
| Threaded profiling rejects `-N2`; Unix fork/execute/wait runs at `-N1` | `rts/RtsFlags.c` profiling restriction and `rts/Schedule.c` `forkProcess` restriction. Unprofiled threaded modes separately run the remaining assertions at `-N2`. |
| Fork-child cleanup retains working threaded fork/exec | `rts/Task.c` `discardTasksExcept` resets inherited task synchronization before freeing vanished parent tasks, backporting upstream commit `39630ab15cc0607103dc4ef3d9089de44ef17c2d`. The installed consumer still checks the child executable's exact exit status. |
| BFD debug-symbol provider | `rts/Printer.c` and `rts/Printer.h`: an installed debug executable loads its own unstripped symbols with `DEBUG_LoadSymbols`, then resolves the exact function address through `lookupGHCName`. An archive check confirms the real `bfd_openr` reference, rather than the no-BFD stub. |
| Binary/package database serialization | `libraries/ghc-binary/src/Data/Binary.hs`, `Data/Binary/Get.hs`, and `libraries/bin-package-db/Distribution/InstalledPackageInfo/Binary.hs`. Package module names use `String`; this source has no `Binary ModuleName` instance. |
| Cabal/old-time/time/Unix/process/mtl and normal bundled interfaces | The imports and APIs in `Consumer.hs` are present in the corresponding bundled libraries. Cabal uses `Distribution.Text.display`; date tests use explicit UTC and `defaultTimeLocale`. Libraries absent from the source bundle are not copied from the 6.10 consumer. |
| Cabal generated registration scripts | Exposed `Distribution.Simple.Program.Run` and `Distribution.Simple.Program.Script` in Cabal 1.8.0.6 supply `simpleProgramInvocation`, its environment/cwd/input record fields and `invocationAsShellScript`. The installed API generates a script with the declared runtime shell; direct execution with an empty tool path checks quoted arguments, environment, cwd and piped input. This is the generator used by `Setup register/unregister --gen-script`. |
| GHC API, DPH, terminal helpers, callbacks and small existing fixtures | Individually reused 6.10 fixtures have unchanged contracts: `compiler/main/GHC.hs`, `GHC/Conc.lhs`, the DPH 0.4 primitive/PArray/vectoriser exports, Haskeline 0.6.2.2, Terminfo 0.3.1.1, and UTF8-string 0.3.6. The selector-GC regression exercises the fix already present in 6.12.3. |
| GHCi debugger, TH, hsc2hs, HPC and Haddock 2.6.1 | `ghc/InteractiveUI.hs`, `libraries/template-haskell`, `utils/hsc2hs`, `utils/hpc/Main.hs`, `utils/haddock`. Haddock receives an existing output directory and its installed data defaults. The documentation fixture checks emitted instance sections for a local data type and class, plus a globally re-exported function, including when the compiler-host interpreter is disabled. |
| Profiled compiler selection | The API consumer uses `-prof` to exercise the profiled GHC API; the builder also retains vanilla/shared API ways and builds Haddock against the vanilla API. Profiled host GHCi/TH are excluded according to the bytecode/linker layout constraint and checked in ordinary registered profiles instead. Ordinary profiled program/library support remains tested in every Integer ABI profile. |
| Strict generated-source agreement | Six Happy 1.18.4 parsers and four source-matched Alex lexers. The comparison-only EOF patch changes just the verified Happy EOF repair data. Normalization removes blank/location lines only; no generator version waives a mismatch. |

Source review and rendering do not establish that the new installed outputs
pass. The exact candidate's automatic CI results provide that evidence.
