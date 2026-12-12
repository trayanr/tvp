# GHC 6.2.2 runtime construction

This separate procedure ports **Andrea Bedini's**
`ghc622/nix/rts.nix` from
[`andreabedini/ghc-bootstrap` at 5ae701d7bc208637aee225dfd11d606718cf218c](https://github.com/andreabedini/ghc-bootstrap/tree/5ae701d7bc208637aee225dfd11d606718cf218c).
The upstream three runtime patches are consumed unchanged from that verified
archive. The BSD-3-Clause attribution and license are retained under
[`bootstrap/haskell`](../../../bootstrap/haskell/README.md) and installed with
the original procedure and patch files. No Nixpkgs expression is imported.

The official source is
https://downloads.haskell.org/~ghc/6.2.2/ghc-6.2.2-src.tar.bz2,
SHA256 `a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
The source bundle versions this internal runtime component; official stable GHC
discovery is configured, with new source layouts requiring qualification.

## Procedure and interfaces

Build the complete vanilla, unregisterised x86_64 Linux LP64 runtime archive:
68 original C units, nine authored `.hc` units and a freshly regenerated
`AutoApply.hc`, giving 78 objects in `lib/libHSrts.a`. Follow the original
Makefile exclusions for Windows DLL startup, the separate PVM SysMan program
and GTK front-panel source. Conditional units for other runtime ways remain
present but their feature branches are not selected in this construction profile.

The declared unregistered `genapply_6_2_2` runs afresh with its complete actual
Pretty provider. The pinned reference's Pretty shim is unnecessary. The runtime
uses the source-hosted compiler's original configure output and independently
measured target headers. Replace its bundled historical `gmp.h` with the exact
declared GMP 6.1.2 header; runtime and consumers select the same provider.
GMP 6.2's lazy zero-limb allocation is incompatible with the Integer/GC ownership
used by these early GHCs (reference decision D52).

The reference patches repair old cast-as-lvalue C, the GC's static/extern
linkage mismatch, and its unsafe low-32-bit megablock classification. The latter
uses a fixed heap base and checks a 64 GiB window; that scope is retained.
GNU89 preserves original inline semantics. Wrapping arithmetic and disabled
strict aliasing preserve the generated `.hc` and pointer-update semantics.
The reference's non-PIE object layout remains explicit. Modern GCC's known
historic declaration/pointer diagnostics are downgraded without changing source
declarations. Make compiles independent objects using `NIX_BUILD_CORES`.

The installed archive, configured public headers, freshly generated source,
object inventory, source/reference/configuration hashes and licenses are
produced before the artifact split. Finalization copies and audits paths.
There is no executable Haskell compiler seed, generated compiler C seed, new
Python source rewriting or dependency on a final native GHC.

## Feature inventory and remaining work

| Interface or upstream option | Scope |
| --- | --- |
| Vanilla unregisterised RTS | Complete native archive, apply/stack tables, allocator/GC, cooperative scheduling, signals, exception/FFI and numeric primitives |
| GMP Integer support | Explicit compatible GMP 6.1.2 dependency and matching public header |
| `p`, `thr`, `thr_p`, `debug`, ticky ways | Supported upstream alternatives; outstanding separate construction/profile qualification, not claimed by this deliberate vanilla bootstrap profile |
| PVM parallel and GranSim ways | Outstanding optional profiles and providers; no PVM source or runtime is advertised here |
| GTK front panel | Outstanding optional GTK dependency/profile; original `Vis*.c` exclusion retained |
| GHCi, Template Haskell, native code generator | Outside the upstream6.2.2 unregisterised x86_64 port; via-C non-interpreter bootstrap is retained |
| Windows DLL and .NET integration | Different platform/ABI; excluded from native Linux profile |
| Target base/Haskell98 and native GHC | Outstanding next source stages on #491, followed by Cabal and ShellCheck #473 |

Two installed checks inspect all 78 archive members and essential defined
symbols, then compile/link/run a C consumer of the installed runtime's actual
floating primitives through its real published headers and GMP provider.
The consumer exercises signed integer/limb encoding, finite float/double
decode/encode, subnormals, negative zero and NaN/infinity predicates. It supplies
ordinary caller-owned GMP limb storage and no replacement base closures or
runtime stubs. It does not initialize the complete Haskell runtime: full GC,
scheduling and Haskell execution must be checked once actual target base is built.
Passing this construction stage does not complete #491 or permit the integration
PR's final merge.
