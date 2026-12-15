# Native GHC 7.8.4

This complete source-era procedure adapts Andrea Bedini's `ghc78/default.nix`
and `common/regen-parsers.sh` at
`5ae701d7bc208637aee225dfd11d606718cf218c`. Attribution and the reference BSD
license remain in `bootstrap/haskell`. The reference's minimal build settings
and comparison waivers are not imported.

The official `ghc-7.8.4-src.tar.xz` archive is 9,128,576 bytes, SHA256
`c319cd94adb284177ed0e6d21546ed0b900ad84b86b87c06a99eac35152982c4`, matching
upstream `SHA256SUMS`. The construction compiler is source-built GHC7.4.2
qualified by CI495. Native Happy1.19.4, including upstream's Applicative
repair, is qualified by CI500; Alex3.1.3 and QuickCheck2.6 have CI498
qualification. Declared LLVM3.0 has CI487 qualification. No external binary
Haskell compiler is added.

GHC7.8 changes the procedure: nested Cabal1.18.1.5, transformers replacing
earlier helper packages, dynamic GHC programs and `-dynamic-too`, handwritten
Haddock2.14.3 parsing, and bundled libffi3.0.11 under `libffi-tarballs`. The
versioned builder owns these choices instead of importing an earlier builder.

## Sources and generation

All six optional upstream repositories are immutable declared source inputs.
Parallel3.2.0.5, stm2.4.4, random1.0.1.1, primitive0.5.2.1, vector0.10.9.1
and eight DPH0.8.0.1 backend packages fit the source-era library bounds. Exact
commits, archive hashes and URLs are literal family records; ordinary builds
do not fetch unpinned repositories.

The precompiled ghc-pwd seed and compiled/generated configuration products are
removed. Eight actual authored grammar products are rebuilt: five Happy parsers
and three Alex scanners. Compiler scanners use upstream's `--latin1`; the
genprimopcode scanner retains UTF8. Actual generator options must reproduce
the pristine shipped products after removing only blank and source location
lines. No comparison data is patched or version mismatch waived. Haddock's
handwritten parser remains authored source.

Original configure, staged `ghc.mk` and installation own compilation/order.
Make retains the Nix jobserver/core budget. Production finishes before the
artifact split. Finalization relocates text metadata, binds drivers/provider
paths and reconstructs the installed package cache.

Configure validation follows this era's `LdIsGNULd` capability in
`mk/config.mk.in`; the earlier `LD_X` setting no longer exists in GHC7.8.
The GNU linker capability, declared GMP/generator paths and BFD headers/libraries
remain required before compilation starts.

## Features and profiles

The default compiler host is dynamically linked, matching upstream's native
Linux `DYNAMIC_GHC_PROGRAMS=YES`. Dynamic-by-default for user output stays
disabled upstream for older Cabal compatibility; host linkage is independent.

| Source-era choice | Behavior |
|---|---|
| Host linkage | Dynamic default; explicit static, profiled static and profiled dynamic profiles |
| Integer ABI | Separate GMP/integer-simple profiles; base and bytestring use that ABI |
| Registration | Registered NCG default; separate unregisterised C/LLVM profiles |
| Haskell libraries | Vanilla, profiling, dynamic and combined `p_dyn` ways |
| RTS | All eighteen compatible ways, including `p_dyn`, `thr_p_dyn`, `l_dyn`, `thr_l_dyn` |
| Unregisterised threading | Threaded compiler/RTS retained with upstream `NOSMP`; registration still gates NCG, SMP and split objects |
| Interpreter, TH, debugger | Enabled in static/dynamic non-profiled hosts, including unregisterised hosts |
| Optional packages | All eight compatible DPH backends and all six repositories; vector bounds/unsafe/internal checks enabled |
| Diagnostics | Compiler assertions, debug/ticky RTS and eventlog ways retained |
| Terminal support | Declared ncurses-backed terminfo/haskeline and ABI-matched libraries |
| FFI | Bundled source3.0.11, installed SONAME6 and static Cffi way archives |
| BFD | Declared BFD, sframe, iberty, zlib and zstd providers |
| Tools | GHC API/package manager, runghc, hsc2hs, hpc, Haddock2.14.3, ghctags |
| Documentation | Haddock/library HTML, theme/LaTeX resources, authored manuals, licenses, source-generation evidence |

Four host choices, two Integer ABIs and two registration choices yield sixteen
selectors. Dynamic selectors reuse canonical outputs. Static hosts use the
historical `registered` profile name; registration itself is independent.

Profiled compiler hosts cannot execute bytecode/TH: this era's ByteCodeItbls
representation omits profiling info-table fields. Upstream excludes DPH for
that reason. Pinned vector executes `ANN type SPEC ForceSpecConstr` during
compilation, so vector and eight DPH packages require a non-profiled host.
Annotations/splices/assertions remain; independent random/primitive packages
remain available in profiled hosts. The default retains every optional package.

Combined profiled/dynamic hosting selects `p_dyn` coherently. It retains compiler
assertions but cannot use the `-debug` RTS: upstream defines no `debug_p_dyn`
or `thr_debug_p_dyn`. Other host profiles retain debug RTS. No defined RTS way
is omitted.

Bundled libffi supplies the supported FFI interface from its exact source.
The compiler's package linker keeps dynamic C-library names independent of
Haskell profiling tags: `Cffi` becomes `ffi`, including `p_dyn`, while static
`Cffi_p` archives and all profiled Haskell/RTS names remain way-specific.
The bundled provider builds real `libffi.so.6`, not a separate `libffi_p` DSO.
`UseSystemLibFFI` is an alternative construction-provider choice; this procedure
selects the owned bundled provider and does not claim a newer system ABI was
qualified. Haskeline uses GHC's actual encoding implementation; legacy-encoding
is explicitly an upstream test switch, and extra libiconv is unnecessary on
GNU libc. Binary's development and Haddock's dev flags change development
warnings/optimization, not installed functionality. Transformers uses base4's
actual Applicative interface.

HsColour source rendering remains #582; native PAPI remains #581. DocBook
DTD/XSL and TeX/dblatex renderers remain #514/#515/#516; authored manuals and
Haddock HTML remain installed. Upstream RTS DTrace is Darwin/Solaris-specific.
DPH's tracing path is an unwired Darwin dylib, not a Linux implementation.
GHC7.8 no longer ships GTK2 FrontPanel; historical restoration remains #579.
These scopes remain actionable on GHC #491.

## Owned repairs and checks

Version-owned patches preserve non-PIC executable addressing while retaining
PIC shared code; bind process/Cabal shell interfaces; retain the libffi
jobserver; probe/link actual BFD providers; carry shared-link provider flags;
preserve Cmm way suffixes; recognize modern assembler GOT relocations; and
search libc before an optional libdl archive. The built ghctags tool is
installed through the original declared-shell wrapper machinery.
Its version-owned wrapper supplies the GHC API's `--topdir` default after user
arguments, preserving explicit overrides. Finalization relocates the wrapper's
binary and compiler-directory paths; installed checks cover both selection modes.
Text relocation selects the actual versioned `runghc-7.8.4` regular wrapper;
its public `runghc`/`runhaskell` symlinks remain intact. The `ghci-7.8.4` wrapper
is selected only for non-profiled hosts, matching upstream installation.
The existing FFI callback check also builds and runs a separate combined
profiling/dynamic executable, checking profiled base/RTS linkage and the real
libffi SONAME through the shared RTS.

The new `p_dyn` declarations need coherent build/install rules: shared-link and
ELF RPATH branches recognize every dynamic way, program dependencies wait for
profiling/combined libraries, and original Cabal installation copies produced
combined interfaces/DSOs. Production requires installed base/Integer/compiler
API combined interfaces and DSOs; consumers exercise the actual ways. An ar
archive is not accepted merely because its filename ends in `.so`.
The Cabal1.18 adapter preserves `LibraryName` values: only the contained name
receives `_p` before `mkSharedLibName` supplies the compiler tag and extension.
Bootstrap `ghc-cabal` uses its original per-tool HC-options hook to enable
`-rtsopts`, accepting the build's `GHCRTS=-K50M` like the ordinary tools covered
by `package-config.mk`. Runtime options are not passed to Haddock's GHC API parser.
Happy1.19.4 keeps its upstream safe-only RTS policy. A build-only declared-shell
launcher clears `GHCRTS` before executing the exact Happy provider, so the
compiler's stack budget does not reach parser generation. The original Make and
Cabal rules use that configured launcher; generator flags and source comparisons
remain unchanged.
Optional package Makefiles follow the original `boot` stage0/stage1/stage2
conditionals over `PACKAGES_STAGE0/1/2`; Template Haskell packages therefore use
the interpreter-capable stage2 compiler. Shared-library dependencies use Make's
second expansion so stage2 packages wait for later-defined stage1 providers in
the same way, including `p_dyn`. Native installed programs live below the era's
`lib/ghc-7.8.4/bin`, as specified by original installation rules.

The earlier fork-child synchronization, public word-float encoders and
vectoriser dictionary fixes are already upstream and are not reapplied. DPH's
provider barrier follows GHC7.8's actual GHCI_WAY home-object format, preserving
TH/ANN dependencies under parallel Make. All patches apply without fuzz or
offsets to the pinned inputs.

Three installed suites cover interfaces, real consumers and tools: strict
source comparisons, registration, declared library/RTS ways, Integer/FFI and
concurrency, native/LLVM backends, supported TH/debugger/DPH, helpers and docs.
Commands that can hang are bounded. Source/evaluation checks do not qualify
new outputs: compilation and signed publication require ordinary automatic CI.
