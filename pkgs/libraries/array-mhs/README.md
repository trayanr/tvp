# Complete array-mhs source profiles

Both published releases, 0.5.8.0 and 0.5.8.1, share one complete source
procedure. This is the actual upstream MicroHs array port, not a local subset.
It supplies the next dependency for Happy #501, the GHC source ladder #491 and
the ShellCheck source migration #473; package coverage is tracked on #506.

Upstream MicroCabal commit bb391ea51b5574ce720efdb5a0edf4be58d36935 explicitly
redirects `array` to `array-mhs0.5.8.0` in Backend/MHS.hs. Ordinary array0.5.8.0
uses GHC.Arr/Base/Exts and cannot replace this MicroHs provider. Neither
MicroCabal nor a new compiler binary seed is used by this recipe.

| Release | Official Hackage archive bytes | SHA256 |
| --- | --- | --- |
| 0.5.8.0 | 12742 | 9dc982f4431ea04b1a13f97442d9d0a2fb113f6bed14f1bac1e6f6e1f63e3c70 |
| 0.5.8.1 | 12725 | 3d0f15bee1e25e178470eb876243220d44f83e51154bc601f59da0cb702de831 |

Official downloads and independent published package hashes agree. Cabal
declares one library with base>=4.5<5, 15 public modules and the two private
IOArray/STArray modules. There are no flags, optional dependencies, executables
or upstream test suites. Root Apache2 license and embedded original BSD notices
are retained in the complete source reconstruction.

| Interface | Scope |
| --- | --- |
| Data.Array / IArray | Complete immutable boxed arrays, index/bounds, updates, accumulation, mapping and instances |
| Unboxed arrays | All upstream scalar/Char/pointer/stable-pointer instances; packed Boolean reads repaired in both releases |
| Mutable arrays | Complete IOArray/IOUArray and strict STArray/STUArray; freeze/thaw/copies and array folds |
| Storable arrays | ForeignPtr ownership, pointer callbacks and mutable Storable instances |
| IO bytes | Word8 hGetArray/hPutArray integration retained |
| Safe/internal/unsafe entrypoints | All declared modules installed and directly imported by the three focused consumers |
| Mutable wrapper Eq | Added upstream only in 0.5.8.1; the recipe records this API boundary and enables its installed identity checks there |
| Lazy ST arrays | Upstream explicitly comments out the lazy-ST MArray instance in Base.hs in both releases; no working lazy-ST integration is claimed |
| GHC compiled library, Cabal registration and Safe Haskell trust | Outside this upstream MicroHs source-module profile; no GHC ABI or GHC trust claim |

The upstream generic unsafeFreeze/unsafeThaw aliases copy using the safe
operations; retain those semantics. Specific internal unsafe conversions retain
their ownership-transfer interfaces. Both releases use the same Base source;
0.5.8.1 otherwise only adds derived mutable-wrapper Eq instances.

## Directly required source repairs

Both upstream releases leave Bool UArray unsafeAt as an explicit unimplemented
error. Read the packed Word with the same quotient/remainder, word size and bit
mask as the existing STUArray Bool implementation. The tests exercise reads,
freeze/copy and bits around a machine-word boundary; do not omit Boolean arrays.

MicroHs0.17 lacks the primitive mutable-array Eq instances required by the
0.5.8.1 wrappers. Backport upstream c815274085ae9addaa79c002dbcb80b718672e8c,
using its existing sameByteString identity primitive for unboxed storage.
Separately, its immutable Mhs.Array Eq incorrectly compares backing allocation
pointers. Compare immutable bounds and elements instead. Mutable arrays keep
pointer identity. The installed consumers check independent immutable values
and mutable aliases/distinct allocations, preserving the intended interfaces.

## Construction and qualification

Inventory and retain all17 modules, verify Cabal version, preserve complete
unmodified sources and notices, then apply the Boolean repair and preprocess
with the declared source-built cpphs1.20.9. Only the Haddock documentation guard
is conditional; no GHC macro or fabricated base version is used. Installation
precedes the artifact split; finalization copies the source artifact. No Haskell
compiler executes during production.

Three automatic installed consumers per release exercise immutable/unboxed,
mutable IO/ST and storable-pointer behavior. The declared source-built
MicroHs0.17 test compiler supplies its actual Mhs.Array/MutUArr/UArr base
interfaces; explicit module paths and -a/empty-i exclude ambient package lookup.
Runtime execution, full feature coverage and repaired provider interfaces are
qualified by ordinary automatic CI, not an ad hoc local build or upstream suite.
