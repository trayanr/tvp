# GHC 7.4.2 source-era installation

All twelve GHC 7.4.2 selections below passed their three installed checks in
[CI495](http://192.168.0.10:8010/#/builders/3/builds/495), exact head
`2daf560fac09bdf97bc128714a839663f68998ec` against the frozen review base
`81ac60fc60706aa4578437225c85b4012d6a3693`. All sixty artifact, final and check
outputs match the frozen plan and passed NAR-content and trusted-signature
verification; all 157 reference-closure signatures and all thirty-six fresh
check completions were verified. The signed publication receipt has SHA256
`93e2d55b4464c1ca0320ac94eba0fef6b94a4c2261b3bdbf5a8bd73538073cd8`.
This qualifies these compiler outputs and installed interfaces. The documented
feature prerequisites and later Haskell/ShellCheck stages remain outstanding;
PR548 retains its whole-route draft hold. GHC6.12.3's CI471 and LLVM3.0's CI487
qualification remain specific to their recorded outputs.

This independent procedure adapts Andrea Bedini's `ghc74/ghc.nix` at revision
`5ae701d7bc208637aee225dfd11d606718cf218c`. Attribution and the reference BSD
license remain in `bootstrap/haskell` and installed provenance. TVP supplies
the declared compiler, tools and libraries. The reference's minimal feature
settings do not establish this source era's supported-feature limits.

The official source is
[`ghc-7.4.2-src.tar.bz2`](https://downloads.haskell.org/~ghc/7.4.2/ghc-7.4.2-src.tar.bz2),
SHA256 `f2ee1289a33cc70539287129841acc7eaf16112bb60c59b5a6ee91887bfd836d`.
The original configure accepts registered GHC 6.12.3 as the construction
compiler. Its stage1/stage2 and original installation procedure establishes
the new compiler and bundled-library ABI. A boot compiler's registration mode
does not dictate the stage2 target's mode.

All six shipped Happy parsers identify version 1.18.6. Four lexer products
match the Alex 2.3.5 source/template era. Their native generators remain
declared prerequisites; the older 6.12 generator choices are not substituted.
All ten authored grammars are restored, including Haddock's moved
`src/Haddock/{Lex,Parse}` inputs. Shipped parser and lexer products remain
comparison data only. Strict comparisons retain location/blank-line
normalization and explicitly verified comparison-data deltas; no generated
source mismatch is waived as a compiler-version difference.
The installed comparison uses writable copies of the six shipped parsers and
the exact EOF-error-path delta already qualified by Happy 1.18.6's GHC7.4.2
generator check. The released parser products predate that backport from 1.18.7.
This changes comparison data only; all ten strict comparisons remain required.

## Installed profiles

Each row has separate integer-gmp and integer-simple outputs, giving twelve
selections. The integer backends own incompatible base/package-database ABIs.
Compiler host linkage and target registration are independent choices.

| Target / compiler host | integer-gmp selection | integer-simple selection |
|---|---|---|
| Registered / ordinary | `ghc_7_4_2` | `packages.ghc_7_4_2.variants.integerSimple` |
| Registered / profiled | `packages.ghc_7_4_2.variants.profiledCompiler` | `packages.ghc_7_4_2.variants.profiledCompilerIntegerSimple` |
| Registered / dynamic | `packages.ghc_7_4_2.variants.dynamicCompiler` | `packages.ghc_7_4_2.variants.dynamicCompilerIntegerSimple` |
| Unregisterised / ordinary | `packages.ghc_7_4_2.variants.unregisterised` | `packages.ghc_7_4_2.variants.unregisterisedIntegerSimple` |
| Unregisterised / profiled | `packages.ghc_7_4_2.variants.unregisterisedProfiledCompiler` | `packages.ghc_7_4_2.variants.unregisterisedProfiledCompilerIntegerSimple` |
| Unregisterised / dynamic | `packages.ghc_7_4_2.variants.unregisterisedDynamicCompiler` | `packages.ghc_7_4_2.variants.unregisterisedDynamicCompilerIntegerSimple` |

`debuggedCompiler` and `compilerAssertions` default to true in every selection;
overrides can disable either boolean. The first selects `GhcDebugged=YES` and
the debug RTS for the compiler executable. The second enables compiler
assertions. These compatible switches do not require another target ABI or
replace user-program profiling, debug or eventlog libraries.

| Feature | Registered target | Unregisterised target |
|---|---|---|
| Optimizer and LLVM 3.0 backend | Enabled | Enabled |
| Native code generator | Enabled | Unsupported by upstream configuration |
| Actual C code generator | Unsupported in registered mode | Enabled |
| GHCi, Template Haskell execution and debugger | Enabled with ordinary/dynamic hosts | Enabled with ordinary/dynamic hosts |
| SMP and threaded RTS | Enabled | Unsupported by upstream configuration |
| Split objects | Enabled | Unsupported by upstream configuration |
| Vanilla, profiling and shared libraries | Enabled | Enabled |
| Compatible debug, profiling and dynamic RTS ways | Enabled | Enabled without threaded ways |
| Eventlog and ticky instrumentation | Enabled through compatible RTS selections | Enabled through compatible RTS selections |
| DPH libraries and vectoriser | Enabled with ordinary/dynamic hosts | Enabled with ordinary/dynamic hosts |
| vector library and all three check flags | Enabled with ordinary/dynamic hosts | Enabled with ordinary/dynamic hosts |
| random and primitive libraries | Enabled with all three host choices | Enabled with all three host choices |
| parallel and STM libraries | Enabled with all three host choices | Enabled with all three host choices |
| FFI/callbacks, hsc2hs, runghc, HPC, GHC API and package manager | Enabled | Enabled |
| Haddock and compatible library HTML | Enabled | Enabled |

`mk/config.mk.in:157–169,308–315` explicitly excludes NCG, SMP and split objects
from unregisterised builds. It does not exclude the interpreter:
`compiler/ghc.mk:322–344` supports `NO_REGS` and non-TNTC info tables. The
debugger needs its explicit `GhciWithDebugger=YES` switch. A registered
`-fvia-C` is deprecated and ignored in this era; it is not evidence that the
registered output has a working C backend (`DynFlags.hs:1680–1681,2378–2385`).

Profiled compiler hosts exclude GHCi, TH execution, the interpreter debugger,
DPH and vector. Upstream `ghc.mk:326–329,380–387` omits interpreter-dependent
packages for `GhcProfiled=YES`. vector 0.9.1 evaluates
`ANN type SPEC ForceSpecConstr` in `Data/Vector/Fusion/Stream/Monadic.hs:104`;
`compiler/typecheck/TcAnnotations.lhs:29–32` requires GHCi for that evaluation.
The upstream annotation remains intact. random and primitive have no such
dependency and remain enabled in every profile. This restriction applies
to all four profiled-host selections, not profiled user programs built with
ordinary/dynamic hosts. The profiled RTS adds `StgProfInfo` to the info
table, while `ByteCodeItbls.lhs:315–395` constructs the normal layout. Ordinary
profiled user programs remain supported. Dynamic hosts retain the interpreter:
`compiler/ghc.mk:312–320` enables shared GHC libraries and keeps their CAFs;
`Linker.lhs:1106–1115` searches shared Haskell libraries for a dynamic host.
The old 6.12 dynamic-host restriction is not inherited.

Upstream provides `debug_p`, `thr_debug_p`, `debug_dyn` and `thr_debug_dyn`
runtime ways. It supplies no `dyn_p` library/RTS way in `mk/ways.mk:25`, so a
compiler host combining profiling and dynamic linkage has no supplied build
procedure and is not one of these profiles. In contrast, the 6.12 restriction
on multi-capability profiling is removed in `rts/RtsFlags.c:1143–1168`.
`forkProcess` acquires all capabilities in `Schedule.c:1611–1643`; these newer
paths need their own installed checks rather than the old `-N1` exemption.

GHC 7.4's original BFD configure probe names
`bfd_uncompress_section_contents`, which Binutils 2.42 no longer exports.
The source patch probes `bfd_init`, the entry point actually called by the
RTS debugger, in both authored and generated configure logic. BFD, libiberty
and header assertions remain mandatory; the installed debugger checks remain
enabled in every profile.

Language extensions follow each package's authored Cabal/module declarations.
The compiler and regenerated grammars enable `BangPatterns` in their own
scope. Enabling it globally changes XHTML's `!` attribute operator parsing;
the installed consumer suite checks that operator and rendered attributes
across the enabled library/RTS ways.

The build's `-K50M` runtime stack budget is passed through `GHCRTS`, not
`SRC_HC_OPTS`. `rules/haddock.mk:57` forwards HC options to Haddock's GHC API
parser, where executable-startup `+RTS` arguments are invalid. The boot
compiler and new tools support this runtime environment; library HTML stays
enabled. The installed Haddock check combines that runtime budget with valid
`--optghc` flags and retains its generated-document assertions.

Bundled libffi3.0.10 is installed with SONAME `libffi.so.5`, and the shared
RTS records that dependency. Its package metadata supplies the GNU/Linux
linker's `-rpath-link` directory for both the in-place RTS and installed RTS.
This resolves indirect libffi references under the declared driver's explicit
sysroot without adding an unavailable installed static libffi archive.
Installed checks retain dynamic consumer linking and assert the RTS metadata,
SONAME dependency and bundled provider.

Unix2.5.1.1 probes `shm_open` and `dlopen` in libc first, retaining separate
`rt`/`dl` fallback libraries when required. On the declared glibc2.39 those
APIs live in libc; empty compatibility archives do not imply unversioned
shared libraries for the interpreter to load. Authored and shipped configure
logic agree. The installed Template Haskell check imports Unix and executes
`getProcessID` during compilation, alongside the existing DPH annotation checks.
It also imports a native home-module splice provider, requiring the compiler's
object loader to resolve an ordinary home object against its installed libraries.
The interface check also rejects stale `rt`/`dl` metadata against the declared
glibc provider. The release's explicit `sourcePatches` selection includes both
the Unix probe and RTS link-path patches; setting builder defaults alone does
not replace an explicit recipe selection.

Dynamic Linux/x86_64 compiler hosts default to PIC for these normal-way home
objects. Their external Haskell data references use the global offset table
even with the normal/static object way; direct references can exceed the old
RTS loader's address range, and its code-stub fallback cannot relocate data.
Object/interface way names stay normal, preserving the loader's module-init
contract. The native code generator retains direct local-data accesses and
the existing rules for other architectures. The RTS accepts the assembler's
GOTPCRELX variants through its existing unrelaxed GOTPCREL calculation.
Runtime closure assertions remain enabled. CI495 qualified this repair in all
four dynamic compiler profiles, including native home-module TH loading and
the retained DPH consumers; earlier production outputs did not validate it.

Haddock 2.11 puts instance tables under `section.i:Class` and `section.i:Type`
anchors. Its installed tooling check verifies those actual instance sections,
the documented answer and the re-exported value anchor with bounded execution.

The Integer archive interface check uses GHC7.4's profiling-only LDV `era`
reference: `CCCS` is now a capability register field, not a required global
symbol. Runtime profiling checks remain enabled. The LLVM3.0 version check
requires its original exit1 and lowercase output, matching the independently
qualified LLVM suite; real LLVM compilation, retained IR and execution remain
mandatory.

## Optional library source ownership

The main release archive omits
`libraries/{dph,random,primitive,vector,parallel,stm}` even though its `packages`
manifest and active build rules support them. The builder supplies immutable
archives from the official `ghc/packages-*` repositories. DPH, random,
primitive and vector use their dedicated `ghc-7.4` branches; no matching
`ghc-7.4.2` release tag exists in those four repositories. parallel and STM
have no such branch, so they use the compatible upstream history commits
listed below, dated 2012-02-25 and 2012-02-28 respectively. None of these pins
is claimed as a per-repository GHC release tag; each predates GHC 7.4.2.

| Source | Pinned revision | Archive SHA256 |
|---|---|---|
| [DPH](https://codeload.github.com/ghc/packages-dph/tar.gz/f6d5bc05241da9b12b97b7b457fb157693225b14) | `f6d5bc05241da9b12b97b7b457fb157693225b14` | `fc5855a6569dff7d2dfd2604ba648dcc12171a32fc404c811f8fdd9cfbb348d6` |
| [random](https://codeload.github.com/ghc/packages-random/tar.gz/2d9439e81640bb0b0eab933354c8f961f34cffa3) | `2d9439e81640bb0b0eab933354c8f961f34cffa3` | `9fc26b5f8f61347f5d81730bc7af5c6b039928819f0588230b1dcc2a3d0196ee` |
| [primitive](https://codeload.github.com/ghc/packages-primitive/tar.gz/75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6) | `75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6` | `73f3e4426eb73f1d1a5221d2f4df9535f2aab71670b7f5fe77e98c73b36af07c` |
| [vector](https://codeload.github.com/ghc/packages-vector/tar.gz/e809bf548d6eb03d02e68ec274b74099e933e7d5) | `e809bf548d6eb03d02e68ec274b74099e933e7d5` | `8fc518fb738545dc3633ac66c601e3bf30871cbbd1839db14d54b5c7c1acf74f` |
| [parallel](https://codeload.github.com/ghc/packages-parallel/tar.gz/78b53f40f875cf1e5b8850111df9f6e63a8cb537) | `78b53f40f875cf1e5b8850111df9f6e63a8cb537` | `666e3746a198757a124848a3f017fb87e593642221677c5d129d660a2f1c1888` |
| [STM](https://codeload.github.com/ghc/packages-stm/tar.gz/f3a4ab56195f943e149ccc14fbfe18c00d2fea70) | `f3a4ab56195f943e149ccc14fbfe18c00d2fea70` | `3ea09c8c11a7e0ab3d6159ddecceb5a15eb11918b15c2246da0e16c386c96bff` |

The eight installed DPH packages are `dph-base`, `dph-prim-interface`,
`dph-prim-seq`, `dph-prim-par`, `dph-lifted-base`, `dph-lifted-boxed`,
`dph-lifted-copy` and `dph-lifted-vseg`. Their versions are 0.6.1.1 except
vseg 0.6.1.2. random 1.0.1.1, primitive 0.4.0.1 and vector 0.9.1 satisfy their
declared bounds alongside this release's base 4.5, ghc-prim 0.2, array 0.4,
containers 0.4 and template-haskell 2.7. Bound compatibility still requires
actual compilation and installed behavior checks.

parallel 3.2.0.2 and STM 2.3 are retained in all twelve selections. parallel's
base, deepseq, containers and array bounds accept the bundled providers,
including deepseq 1.3.0.0. STM explicitly selects its `base4` flag and this
release's base/array ABI. Parallel evaluation and transactional operations
retain meaningful sequential behavior on unregisterised targets; only true
SMP execution is excluded there.

`rules/extra-packages.mk` discovers these optional directories from the
manifest; there is no `BUILD_DPH` toggle. Each added package receives the
original `boot` script's package Make stanzas. DPH's own `ghc.mk` retains its
TH/annotation dependencies and way-specific object ordering. vector's
compatible `BoundsChecks`, `UnsafeChecks` and `InternalChecks` are all enabled
on the eight ordinary/dynamic-host selections. The four profiled hosts omit
vector under the verified annotation/GHCi ABI restriction above.
The lifted implementations remain separately selectable packages. GHC 7.4
removed the `-fdph-{seq,par,this,none}` flags; consumers select
`-package dph-lifted-{boxed,copy,vseg}` and use `-fvectorise` where appropriate.

Assertion-enabled vectorisation retains the scalar-function argument invariant
while admitting constant superclass dictionaries. `Ord`'s `Eq` superclass
selector has no value arguments and uses the existing dictionary branch rather
than a scalar closure. The DPH consumer checks vectorised arithmetic and `min`
through both copy and vseg implementations; compiler assertions remain enabled.

Dynamic-host annotation and Template Haskell compilation waits for the actual
shared provider libraries and completed objects in the pinned DPH home-module
closure. Interface files alone can exist before those objects are finished.
These prerequisites preserve parallel builds while preventing the interpreter
from loading a provider that is still being written.

## Verified exclusions and remaining qualification

| Integration | Exact scope / tracking |
|---|---|
| vector and DPH on profiled compiler hosts | All four registered/unregisterised and Integer-ABI profiled-host selections cannot execute their annotations/TH without GHCi. Ordinary/dynamic hosts retain the original sources and all supported library ways; random/primitive remain available on every profile. |
| DPH DTrace | The declared Cabal flag is unwired. The supplied native provider builds a Darwin `.dylib` using `-dynamiclib` and `install_name_tool`; the Linux procedure is absent. Its enabled Haskell branch also lacks the required `unsafePerformIO` import. This exact upstream/platform integration remains outstanding on #491. |
| PAPI | Compatible native provider and active link qualification remain on #581. |
| GTK2 runtime front panel | Provider #579 and actual nonrecursive RTS build wiring remain outstanding on #491. |
| Source-coloured Haddock | Compatible HsColour provider #582; ordinary Haddock remains enabled. |
| DocBook HTML/PDF/PS and LaTeX manuals | Native DTD/XSL/dblatex/TeX prerequisites #515/#514/#516; authored manual sources remain retained. |
| GPH/PVM and GranSim remnants | Missing `concurrent`/PVM interfaces and obsolete collector bindings require source/provider qualification on #491. |

Windows and Darwin interfaces are outside this x86_64 GNU/Linux procedure.
These exclusions do not waive supported features in other source eras.

Compilation and original installation precede the artifact split. Finalization
relocates text drivers and package metadata, rebuilds the relocated cache,
binds declared runtime defaults and audits ELF paths. Focused installed suites
cover source regeneration, compiler/library interfaces, actual runtime ways,
backend selection and bundled tooling for these new output identities.
Buildbot owns the automatic catalogue run and publication. Qualification must
record the exact tested head, producer/check outputs and signed NAS evidence;
none of those passes is claimed here yet.
