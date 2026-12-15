These are three focused suites against the installed GHC 7.4.2 output. The
complete source-era test procedure and its fixtures live here. They do not
import an older compiler's test procedure or run the upstream testsuite.
Automatic catalogue CI owns compilation and execution of these checks.

Each runtime consumer, foreign callback, generated script, interpreter and
debugger session has a 120-second limit with a five-second termination grace.
The small LLVM backend compilation has a 300-second limit. Other compilation
uses the normal CI budget. Test scripts fix locale, timezone, terminal data and
home directory, and clear ambient GHC/runtime paths.

The same three checks apply to registered and unregisterised code generation,
normal/profiled/dynamic compiler hosts, and the two separate Integer ABIs.
The builder's source-derived feature metadata selects supported operations:
unregisterised outputs use actual C code generation, without NCG, SMP or split
objects; profiled compiler hosts omit the incompatible interpreter/TH/DPH
execution, while retaining profiled libraries and programs. vector's upstream
`ANN type SPEC ForceSpecConstr` also requires the interpreter: its boxed,
unboxed, primitive and storable checks remain enabled in every runtime mode
on the eight ordinary/dynamic hosts, with absence asserted on the four
profiled hosts. random, primitive, parallel and STM remain installed and
exercised in every profile. Dynamic compiler
hosts exercise their shared GHC API and ordinary interpreted modules, rather
than claiming unrestricted loading of user `-dynamic` object files.

Source contracts audited in the official
[GHC 7.4.2 source](https://downloads.haskell.org/~ghc/7.4.2/ghc-7.4.2-src.tar.bz2):

| Check | Source contract |
| --- | --- |
| Exact package IDs and selected Integer ABI | `libraries/*/*.cabal`, `ghc.mk` package lists. This release adds Hoopl 3.8.7.3, deepseq 1.3.0.0, Haskell2010 1.1.0.1 and binary 0.5.1.0; binary replaces the older hidden `ghc-binary` package and is exposed by its Cabal default. Native helper libraries and xhtml are explicitly installed by the builder. |
| Installed library layout and package cache | `ghc.mk`, `utils/ghc-pkg/Main.hs`, `utils/ghc-cabal/Main.hs`, `utils/hsc2hs/ghc.mk`. Both time libraries retain their own installed headers. |
| Every declared RTS/library way and dynamic compiler host | `mk/config.mk.in`, `mk/ways.mk`, `rts/ghc.mk`, `ghc/ghc.mk`. Archive checks cover normal/profiling Integer isolation; ELF checks establish actual shared base and compiler linkage without an ambient library path. |
| Integer arithmetic and runtime encoders | Both Integer packages and public RTS word encoders. Runtime input prevents folding of the large positive/negative mantissa conversions to Float and Double. Vanilla integer-gmp must not reference the profiling LDV `era`; its profiling archive must reference it. GHC7.4 stores `CCCS` in the capability register table, so an undefined global `CCCS` is not its profiling contract. |
| Profiled threaded SMP and fork/exec/wait | `rts/RtsFlags.c:1143`, `rts/Schedule.c:1611`, `rts/Task.c`. Unlike 6.12, this release accepts explicit profiled `-N2` and acquires all capabilities for `forkProcess`. Every supported threaded runtime mode runs at both `-N1` and `-N2`, retaining the exact child exit-status assertion and phase markers. The profiled selector-GC consumer also runs at `-N2`. |
| Eventlog framing, payload sizes and scheduling/GC | `includes/rts/EventLogFormat.h`, `rts/eventlog/EventLog.c`. STARTUP now advertises its real two-byte payload, and thread IDs are already 32-bit. The parser consumes the complete file through its end marker and requires startup, thread creation/run, forced GC start/end, and the selected capability count. |
| Cabal, process, Unix, mtl, dates and generic data | The corresponding bundled interfaces. `Data.Data` supplies the generic constructor API; the separately distributed `syb` package is no longer in this source manifest. UTC dates and locale are explicit. Source-era base 4.5 replaces the discontinued bundled base-3 compatibility layer. |
| Binary/package database serialization | `libraries/binary`, `libraries/bin-package-db`. The installed serializer's parameter remains `InstalledPackageInfo_ String`; the bundled Cabal module-name wrapper does not supply a Binary instance. |
| Hoopl and language compatibility packages | Hoopl's exposed unique supply and unique-map operations are exercised together. Separate invocations expose only Haskell98 or Haskell2010 to avoid ambiguous Prelude wrappers. |
| Optional libraries in every compatible runtime mode | random 1.0.1.1 uses a deterministic fixed-range generator; primitive 0.4.0.1 writes, reads, freezes and indexes real byte arrays; both remain in every host profile. vector 0.9.1 exercises boxed, unboxed, primitive and storable vectors on ordinary/dynamic hosts; its upstream ANN pragma requires GHCi and is incompatible with profiled hosts. parallel 3.2.0.2 evaluates an actual strategy; STM 2.3 checks transactional reads/writes, retry/orElse rollback and a concurrent handoff on all profiles. |
| Real code generation | `compiler/main/DynFlags.hs`, `DriverPipeline.hs`, `docs/users_guide/codegens.xml`. Registered builds use NCG/split objects; `-fvia-C` is a no-op in this source era. Unregisterised builds retain and inspect their actual C output. Every output compiles and runs a real `-fllvm` consumer using explicitly declared LLVM 3.0 `opt` and `llc`, and retains its generated LLVM IR. The bounded LLVM version probe requires original exit1 and lowercase `llvm version 3.0`, matching LLVM's qualified installed suite. |
| Cabal registration scripts | Cabal 1.14.0 `Distribution.Simple.Program.Run` and `.Script`. The generated script must use the declared runtime shell and preserve quoted arguments, environment, cwd and piped input when executed with an empty tool path. |
| Installed tools and interpreter | GHC API target/module lookup, hsc2hs C ABI constants, real foreign callback, BFD symbol identity where enabled, runghc, GHCi breakpoint/continue, TH evaluation, HPC coverage, and profiled compiler execution. Bounded TH compilation imports Unix and runs `getProcessID` in `runIO`, requiring the real native provider load used by DPH annotations. It also compiles and loads a native home-module splice provider and compares its result with the local splice's answer, 42. Dynamic compiler hosts must resolve that normal-way object against shared Haskell data. |
| Bundled shared libffi | Shared RTS `DT_NEEDED` names `libffi.so.5`, which must exist in the installed RTS directory. RTS `ld-options` must include its relocated GNU `-rpath-link` directory. Existing dynamic consumer modes compile and execute through that transitive provider with no ambient library path. |
| Haddock 2.11.0 | `utils/haddock/src/Haddock/Backends/Xhtml`. The installed default Ocean theme and JavaScript are required. The invocation keeps the runtime stack budget in `GHCRTS` while passing valid compiler flags through `--optghc`. Generated XHTML must contain documentation, the local class/type instance sections, and the globally re-exported function anchor, including when host interpretation is disabled. |
| Strict generated-source agreement | Six Happy 1.18.6 parsers and four Alex 2.3.5 lexers, including the new `Haddock/{Lex,Parse}` paths. Writable shipped comparison copies receive the exact GHC7.4.2 EOF template delta already qualified in Happy's generator check; patching forbids fuzz and offsets. Comparison removes blank/location lines only and still requires all ten products to agree. |

DPH's eight-library group and random/primitive/vector sources are optional
repositories named by the official `packages` manifest, absent from the main
source archive. Their upstream `ghc-7.4` branches supply these exact source-era
packages:

| Repository revision | Package IDs |
| --- | --- |
| [DPH f6d5bc05241da9b12b97b7b457fb157693225b14](https://github.com/ghc/packages-dph/tree/f6d5bc05241da9b12b97b7b457fb157693225b14) | dph-base, dph-prim-interface, dph-prim-seq, dph-prim-par, dph-lifted-base, dph-lifted-boxed and dph-lifted-copy 0.6.1.1; dph-lifted-vseg 0.6.1.2 |
| [random 2d9439e81640bb0b0eab933354c8f961f34cffa3](https://github.com/ghc/packages-random/tree/2d9439e81640bb0b0eab933354c8f961f34cffa3) | random 1.0.1.1 |
| [primitive 75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6](https://github.com/ghc/packages-primitive/tree/75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6) | primitive 0.4.0.1 |
| [vector e809bf548d6eb03d02e68ec274b74099e933e7d5](https://github.com/ghc/packages-vector/tree/e809bf548d6eb03d02e68ec274b74099e933e7d5) | vector 0.9.1 |
| [parallel 78b53f40f875cf1e5b8850111df9f6e63a8cb537](https://github.com/ghc/packages-parallel/tree/78b53f40f875cf1e5b8850111df9f6e63a8cb537) | parallel 3.2.0.2 |
| [stm f3a4ab56195f943e149ccc14fbfe18c00d2fea70](https://github.com/ghc/packages-stm/tree/f3a4ab56195f943e149ccc14fbfe18c00d2fea70) | stm 2.3, selecting its supported base4 configuration |

Installed checks exercise both sequential/parallel primitive arrays, the boxed
reference implementation's supported unvectorised API, and real vectorisation
against both copy/vseg lifted implementations.
The vectorised fixture checks arithmetic and the exported `min` operation,
including the vseg library's `Ord`/`Eq` superclass support.
It imports only the generic array interface and qualifies DPH integer operations,
so different copy/vseg Prelude re-exports cannot introduce ambiguous operators.
This release removed the old
`-fdph-seq/-fdph-par` switches; explicit package selection follows its upstream
examples. The profiled-host interpreter restriction applies to the eight DPH
packages and vector through `PKGS_THAT_USE_TH`. vector's original annotation
is retained; its absence is a verified host-ABI constraint, not a build-volume
exception. random and primitive remain outside that gate.

Source review and rendering do not establish that the outputs pass. Only the
exact candidate's automatic CI results provide that evidence.
