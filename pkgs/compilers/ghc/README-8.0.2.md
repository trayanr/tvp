# Native GHC 8.0.2

This independent procedure adapts Andrea Bedini's `ghc80/default.nix` and
`common/regen-parsers.sh` at `5ae701d7bc208637aee225dfd11d606718cf218c`.
Attribution and BSD licensing remain in `bootstrap/haskell`. The reference's
minimal feature selection and comparison waivers are not imported.

The official source archive is 10,687,760 bytes, SHA256
`11625453e1d0686b3fa6739988f70ecac836cadc30b9f0c8b49ef9091d6118b1`, matching
upstream `SHA256SUMS`. Its source boundary introduces Cabal1.24.2.0,
base4.9.1.0, ghc-prim0.5.0.0, Template Haskell2.11.1.0, ghc-boot-th,
ghc-boot, ghci and three external interpreter helpers. GHC7.8.4 bootstraps the
original configure/staged make/install procedure. LLVM3.7.1 supplies the
backend required by `compiler/llvmGen/LlvmCodeGen/Base.hs`; modern GMP supplies
integer-gmp's limb ABI. The pre-GHC8 lazy-mpz ownership restriction no longer
applies. Production ends before the artifact split; finalization relocates
metadata, binds driver/runtime providers and reconstructs the package cache.

GHC8's package renderer omits empty `ld-options` fields. Finalization restores
an omitted empty field before adding the declared runtime providers, retaining
the exact single-field checks, original linker options and package-DB checks.
This affects only finalization and preserves the compiled artifact identities.

## Authored generation

Four Happy1.19.5 parsers and three Alex3.1.3 scanners reproduce the seven
pristine shipped products with only blank/source-location line normalization.
ParserCore is absent in this era. Compiler Alex scanners use Latin1; the
opcode scanner retains UTF8. Haddock2.17.3 keeps its handwritten parser.

Happy's canonical MicroHs binary remains unchanged. The caller prepares private
ordinary templates with the original Setup CPP defines through qualified
GHC7.8.4, retaining its original line/CVS transformations. The caller then
selects these templates with `-t` and the documented `+RTS -K8M -RTS` budget:
8,000,000 MicroHs stack slots, 64,000,000 bytes on x86_64. This is required by
the full compiler grammar and is not a comparison waiver. The private template
hashes, source manifests, generated products and pristine counterparts are
installed as provenance. No generated Haskell products or precompiled
`ghc-pwd` executable replace authored source.

## Feature matrix

The original8.0.2 installer puts RTS and bundled libffi in
`lib/ghc-8.0.2/rts`; the package name/version remains `rts-1.0`. Production
assertions, linker metadata and installed checks use that source-owned layout.
The release manifest groups random, primitive and vector under the DPH tag.
Their compatible pinned sources are selected independently with the ordinary
`extra` tag; the incompatible DPH family remains disabled. The32-package
inventory and real library consumers retain their assertions.

The pinned vector0.11.0.0 also backports its upstream
[`db574989ade9`](https://github.com/haskell/vector/commit/db574989ade94315caeb18131063dcf65622825d)
fix for #104. Primitive0.6.1.0 intentionally exports `fromList` and
`fromListN`; vector qualifies its own functions in its export list, `IsList`
instance and `Traversable` implementation. Both libraries keep their public
interfaces. Installed consumers check the vector instance, primitive-array
conversions and vector traversal in the existing runtime-way matrix.

| Source-supported interface | Selection |
|---|---|
| Compiler hosting | Dynamic default; static, profiled static and profiled dynamic selectors |
| Integer and target ABI | GMP/integer-simple and registered/unregisterised selectors, sixteen distinct combinations |
| Backends | Registered NCG/LLVM; unregisterised C/LLVM; SMP/split objects require registration |
| Haskell libraries | Vanilla, profiling, dynamic and combined `p_dyn` |
| RTS | All eighteen compatible source-defined ways, including threaded, debug, profiling and eventlog combinations |
| Interpretation and TH | GHCi, annotations and TH in all host profiles; separate vanilla/profiled/dynamic/profiled-dynamic external helpers installed |
| Profiled hosts | Stage2 wrappers default to external interpretation; explicit user flags can override |
| Debugger | Internal debugger in ordinary static/dynamic hosts; upstream external interpreter does not support it |
| Diagnostics | Compiler assertions, debug/ticky RTS, BFD debugging and eventlogs |
| Compatible extras | Parallel3.2.1.0, STM2.4.4.1, random1.1, primitive0.6.1.0 and vector0.11.0.0, exact release gitlinks |
| Vector | Bounds, unsafe and internal checks enabled; source annotations preserved in all profiles |
| Tools and libraries | GHC API/package manager, ghc-boot serializer, runghc, hsc2hs, hpc, ghctags and Haddock2.17.3 |
| Documentation | Haddock/library HTML, authored manuals, licenses and generator evidence |
| Optional native integrations | Nullable `libdw`, `sphinx`, `hscolour`, `tex` providers, with explicit dependencies when selected |

Combined profiling/dynamic support extends the owning make and Cabal UnitId
installation rules. The external loader preserves the profiling tag in DSOs,
object suffixes and temporary shared links. A fourth `ghc-iserv-prof-dyn`
helper matches the combined ABI, using the existing `p_dyn` program and
`thr_p_dyn` RTS ways; vanilla, static profiling and dynamic helpers remain.
Combined profiled/dynamic compiler hosts retain assertions but omit host
`-debug`, because no `debug_p_dyn` RTS way is defined. The complete supported
RTS ways remain installed.

CI530 proved why the combined helper must link dynamically. The original
static `ghc-iserv-prof` contains only a subset of base, while the loader assumes
base and Template Haskell are already present. Explicitly loading base's DSO
restores missing lookups but creates separate stdout CAFs: this source era's
required `-Bsymbolic` binding keeps compiled `print` on its DSO-local handle.
A real `p_dyn` helper shares one base DSO with interpreted code and TH providers.
Its installed ELF dependencies must include profiled base and threaded
profiling RTS. Existing stdout assertions remain, and both profiling ways run
the deterministic constructor heap-profile selector check. The new helper
omits `-debug` because no `debug_p_dyn` way exists; the original three helpers
and all supported runtime ways retain their selections.

## FFI and source-specific repairs

GHC8.0.2 owns the bundled libffi3.2.1 archive in its verified official source:
`libffi-tarballs/libffi-3.2.1.tar.gz`, SHA256
`d06ebb8e1d9a22d19e38d63fdb83954253f39bedc5d46232a05645685722ca37`.
The original `libffi/ghc.mk` configures and builds this source, installs its
headers and shared SONAME6 alongside RTS, and supplies static Cffi archives
for the selected ways. This is the deliberate supported implementation of the
same FFI interface. `--with-system-libffi` is an alternative provider choice,
not an additional installed capability; it is not needed to enable FFI. Its
source-contained provenance, license and archive identity are retained.

The patch is specific to this source era: declared process/Cabal shells,
GNU11 C ABI and non-PIE branch, explicit BFD/shared provider links, Cmm way
suffixes, p_dyn generation/install/loading, native ELF object sizes, utility
installation ordering and recursive libffi jobserver propagation. The upstream
`sync` workaround for libffi parallel generation remains. Already upstream
GOTPCRELX handling, libc-first dlopen, glibc execvpe routing and BFD macros are
left intact.

Stage1's explicit C main enables RTS options through `RtsConfig`, including
when compiled by GHC7.8.4. Only the newer hook fields remain behind upstream's
GHC7.11 guard. `-rtsopts` has no effect with `-no-hs-main`; omitting the config
assignment rejects the build's inherited `GHCRTS=-K50M` before version probing.
The installed interface also checks startup with that explicit stack budget.

The simplifier also backports upstream commit
[`de4723fd6d97`](https://github.com/ghc/ghc/commit/de4723fd6d97b285bb754d8b95531c86d34c4032).
Coercion beta-reduction must simplify its argument under the captured
environment before adding it to the substitution range. The existing strict
binding path already does this; the patch removes the premature insertion of
the unsimplified argument. CI524 exposed the invalid range while compiling
profiled `base/System/IO.hs`. Both substitution assertions, compiler assertions,
profiling and all four library ways remain enabled. The ordinary source build
and installed consumers remain the regression gates.

Imported profiling cost centres also backport upstream
[`95ec7c88c722`](https://github.com/ghc/ghc/commit/95ec7c88c7223508db3ba91d6ab9e303d0b062ad),
GHC #15723. Cross-module centres need indirect dynamic references; local
centres and cost-centre stacks keep direct addressing. The later upstream
dynamic-reference predicate is expressed through this era's existing `WayDyn`
condition. The installed consumer suite uses upstream's small `T15723A/B`
modules to inspect external/local NCG relocations and link a profiled shared
object. The hsc2hs header installer creates its destination in its own rule;
this source era has no `install_topdirs` target. Both repairs address CI525.

The external interpreter backports upstream
[`3ce0e0baad05`](https://github.com/ghc/ghc/commit/3ce0e0baad05352e2e1ca439794b6f9f2325ef2b)
with its Solaris guard. Static helpers export their RTS definitions in ELF's
dynamic symbol table so that loaded profiling-dynamic libraries can resolve
them. Installed checks inspect those exports and retain all four external
TH/bytecode ways.

The constructor info-table repair adapts the runtime layout corrections from
upstream [`ec22f7ddc81b`](https://github.com/ghc/ghc/commit/ec22f7ddc81b40a9dbcf140e5cf44730cb776d00)
without importing the later ghc-heap package. hsc2hs generates one layout, but
the profiling interpreter links a larger RTS layout: allocation, field offsets
and TNTC info pointers must use the helper's actual runtime layout. Profiling
type and value descriptors use the same source names as compiled constructors,
carried explicitly through the helper protocol. A deterministic heap-census
check requires both selectors to retain an interpreted constructor. Without this correction,
unregisterised profiling bytecode interprets the descriptor address as payload
counts and requests an enormous allocation. CI529's “Out of memory” was this
layout defect, with no worker OOM evidence. The installed local-constructor
and explicit-GC check remains the behavioral regression gate.

The source era selects the existing TVP `gcc_9.full` base for every8.0.2 profile.
The [January2017 upstream release](https://www.haskell.org/ghc/download_ghc_8_0_2.html)
documents builds made on Debian8 Jessie, whose
[GCC4.9 packages](https://sources.debian.org/src/gcc-4.9/) were4.9.2. GCC9.5 is a
tested intermediate TVP provider, rather than a claim about the exact compiler
used for every historical binary distribution.
GCC9.5 compiles all nine original diagnostic-counter fixture cases under the
same `-Werror=unused-but-set-variable` policy that GCC16 rejects. The original
Sweep, scheduler and shutdown sources remain intact, including their counters,
assertions and worker-drain conditions. A version-scoped base override keeps
earlier qualified GHC outputs unchanged; the effective base also supplies the
installed C driver, runtime binding and test tools. The GHC7.8 boot compiler
remains its independently qualified construction input.

## Recursive orphan-instance interfaces

The upstream fix for GHC #14128 is backported from
[`db3a8e168ad81f54ec58eebc4c75a0eaad889daf`](https://github.com/ghc/ghc/commit/db3a8e168ad81f54ec58eebc4c75a0eaad889daf)
to this era's `Desugar.mkDependencies`. A legal `SOURCE`/hs-boot cycle can put
the defining orphan-instance module in its own transitive imports. Filter that
self-reference before writing `dep_orphs`, retaining this release's canonical
sorting. Keep the renamer assertion, other dependencies, instances and
`dep_finsts` behavior unchanged. The GHC8.8 per-pass instance split exposes the
bug when GHC8.0 builds its stage one; this is a repair to the public provider,
not a consumer-only bootstrap profile. Bounded installed checks compile and run
the recursive orphan graph with both the repaired provider and GHC8.8.

## Outstanding supported work

Native elfutils/libdw (`dwfl_attach_state`, #608), Sphinx HTML/man (#606),
HsColour source links (#582), and XeLaTeX/makeindex PDF (#516) still need their
providers. Nullable recipe inputs wire these integrations when available;
their absence remains outstanding work. PAPI has no active runtime/configure
option in this source era. DTrace's configure path admits Darwin/Solaris targets and is
outside this x86_64-linux implementation.

All five compatible extras are pinned and enabled. Exact DPH release gitlink
`33eb2fb7e178c18f2afd0d537d791d021ff75231` (archive SHA256
`a11ad24fe20cf7c3fc3c8d96a06ea854e91547eab53ada71f2983d01c089dfde`)
still requires base4.8, TH2.10, ghc-prim0.3 and ghc7.*, incompatible with this
release's base4.9/TH2.11/ghc-prim0.5. Its eight libraries remain explicit
outstanding entries. Bounds are not relaxed and unrelated revisions are not
substituted. A real compatibility port or verified alternative source is
required before claiming that feature complete.
