# GHC 6.12.3 source-era installation

This independent builder adapts Andrea Bedini's `ghc612/default.nix` and
`common/regen-parsers.sh` at revision
`5ae701d7bc208637aee225dfd11d606718cf218c`. The reference BSD license and
attribution remain in `bootstrap/haskell` and installed provenance. TVP supplies
the declared compiler, tools and libraries; no reference Nix expression or
Nixpkgs package set is imported.

The official source is
[`ghc-6.12.3-src.tar.bz2`](https://downloads.haskell.org/~ghc/6.12.3/ghc-6.12.3-src.tar.bz2),
SHA256 `6cbdbe415011f2c7d15e4d850758d8d393f70617b88cb3237d2c602bb60e5e68`.
It introduces the nonrecursive `ghc.mk` procedure. The original configure,
stage1/stage2, bundled-library and install rules use registered GHC 6.10.4,
qualified with both profiles and six installed checks in CI461. Old recursive
Makefile targets and repairs from GHC 6.10 are not authoritative for this era.

All six shipped Happy parsers identify version 1.18.4. Four lexer products
instead match the Alex 2.3.2 source era, including its strict scanner template
and corrected action right context. Alex 2.1 produces different code and Alex
2.3.3 changes template identifiers again. The native Alex prerequisite remains
in the same Haskell integration PR. All ten authored grammars are restored,
including the two Haddock grammars missed by the reference restoration helper.
Shipped generated files are comparison data only. Strict comparisons allow
only existing location/blank-line normalization and the explicit Happy EOF
comparison-data delta; generator-version differences never waive a mismatch.

| Selection | Installed compiler / integer ABI |
|---|---|
| `ghc_6_12_3` | Registered threaded compiler, integer-gmp |
| `variants.integerSimple.ghc_6_12_3` | Registered threaded compiler, integer-simple |
| `variants.profiledCompiler.ghc_6_12_3` | Profiled compiler, integer-gmp |
| `variants.profiledCompilerIntegerSimple.ghc_6_12_3` | Profiled compiler, integer-simple |

The integer backends cannot share one base ABI/package database. Each selection
retains compatible vanilla, profiling and shared libraries, both DPH backends,
the bundled tools and all installed helper libraries. The compiler-private
`ghc-binary` remains hidden by default and explicitly selectable. Haskeline and
terminfo use declared ncurses and GNU libc iconv. integer-gmp uses GMP 6.1.2's
pre-lazy-zero limb allocation behavior; integer-simple uses its own authored
implementation.

| Feature | Enabled behavior / exact source scope |
|---|---|
| Native and via-C code generation, SMP, optimization, split objects | Enabled with the original build dependencies and Nix core budget |
| GHCi, Template Haskell execution, debugger | Enabled in both ordinary compiler/integer selections |
| Profiled compiler executable | Separate profiles; new `ghc.mk` permits compiler threading, unlike the old 6.10 Makefile guard |
| Profiling, debug and threaded target runtimes | Enabled; profiling accepts `-N1` only (`rts/RtsFlags.c:957–977`), while unprofiled SMP consumers retain `-N2` checks |
| Shared Haskell libraries and RTS | Enabled: `mk/config.mk.in:214–227,253` supports `dyn`; the old 6.10 nonworking-shared restriction does not apply |
| Eventlog | Enabled `l` and `thr_l` ways, checked through actual event output |
| Ticky | Uses the debug RTS in this era; profiling/threaded ticky combinations remain explicitly unsupported by `rts/ghc.mk:320–324` |
| DPH/vectoriser | All six original stage2 packages; sequential and parallel backends separately selectable |
| FFI and callbacks | Bundled libffi 3.0.8 is owned by the verified source archive |
| BFD debug symbols | Declared Binutils 2.42 BFD/libiberty/sframe and its explicit zlib/zstd dependencies |
| hsc2hs, runghc, HPC, GHC API and package manager | Original installed interfaces/defaults, including `package.conf.d` and its rebuilt binary cache |
| Haddock 2.6.1 / library HTML | Enabled using the retained vanilla GHC API in every selection; compiler profiling separately retains its profiled API |

The profiled compiler's interpreter remains incompatible: the bytecode
info-table construction in `compiler/ghci/ByteCodeItbls.lhs:322–396` lacks the
host profiling fields, and `Linker.lhs:275–280` loads normal-way object code.
Only those profiled-host GHCi/TH-execution/debugger interfaces are excluded;
ordinary registered selections retain them. `forkProcess` still rejects
multiple capabilities (`rts/Schedule.c:1578–1583`), so process checks run at
`-N1` and independent unprofiled concurrency checks run at `-N2`.

Modern GNU adaptations apply to the owning active source paths: C configure
probes, via-C common/ICF flags, mangler physical lines, declared process shell,
glibc execvpe, full helper-package installation, libffi tool/jobserver forwarding
and the x86_64 debug stack register. The invalid literal pragma macros in
`includes/Rts.h` become `_Pragma`; the valid adjacent `__builtin_expect` branch
is retained. Executable non-PIE flags are kept separate from shared-library PIC
flags. The selector-GC fixes backported to 6.10 are already present here.
The declared Binutils provider builds PIC support archives: its prior BFD
archive failed a shared consumer with `R_X86_64_TPOFF32` against `bfd_error`.
The owning Binutils recipe and installed development check repair that defect;
debug shared RTS ways remain enabled.

Compilation and original installation precede the artifact split. Finalization
relocates only known text, rebuilds the relocated package database cache, binds
the declared installed defaults and repairs/audits ELF runtime paths. Three
small installed suites per selection cover interfaces/source regeneration,
actual consumers/runtime ways and bundled tooling. New outputs require normal
automatic CI and signed publication; source review is not a runtime pass.

| Outstanding integration | Scope and tracking |
|---|---|
| PAPI | Missing compatible native provider #581; qualify active PapiLibDir link wiring when it lands |
| GTK2 runtime front panel | Missing provider #579 and missing new-build-system wiring; active `rts/ghc.mk` excludes Vis sources and does not consume the old toggle |
| Source-coloured Haddock | Missing HsColour #582; ordinary Haddock remains enabled |
| DocBook HTML/PDF/PS and LaTeX manuals | DTD/XSL/dblatex/TeX prerequisites #515/#514/#516; authored sources remain installed |
| Multi-capability profiling and profiled-host interpreter | Explicit source/ABI restrictions above, #491 |
| GPH/PVM and GranSim remnants | Flags request an absent `concurrent` package/PVM interface; GranSim calls `MarkRoot` while the active collector only provides private `mark_root`, #491 |

Windows and Darwin interfaces are outside this x86_64 GNU/Linux profile.
Missing supported integrations remain outstanding on their owning issues.
Build cost, worker capacity and recipe size exclude no feature.
