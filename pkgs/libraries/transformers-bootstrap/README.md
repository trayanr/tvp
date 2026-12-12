# Complete transformer modules for the MicroHs source floor

This is the deliberate transformers-bootstrap0.6.3.0 source-module profile,
needed by mtl2.3.2 and Happy #501 before the source GHC provider #491 exists.
The primary ShellCheck source/development claim remains #473.
[transformers #502](https://github.com/trayanr/tvp/issues/502) retains later
GHC/Cabal and Generic integration work.

Official source: https://hackage.haskell.org/package/transformers-0.6.3.0/transformers-0.6.3.0.tar.gz
(44,206 bytes), SHA256
`5168de8f2f07932968eb8349da1093b3c1f1e63fb7a5447b481618ea733ff683`.
Independent downloads and published hash metadata agree. Cabal version0.6.3.0;
BSD3; one library, no flags, no optional dependencies, only base>=2&&<6.
No executable, generated compiler payload or external compiler seed is present.

## Installed profile and complete interfaces

Install every one of the24 common exposed modules under
`lib/transformers-bootstrap/src`. All strict/lazy/CPS choices coexist and remain
separately importable; the default State/RWS/Writer facades are preserved too.
Backwards/Lift, Signatures/Class, Accum/Cont/Except/Identity/Maybe/Reader/Select,
Constant/Reverse, all effects and compatible modern base instances remain.
This includes MonadIO/Fail/Fix/Zip, lifted Eq1/Ord1/Read1/Show1, Contravariant,
Bifunctor/Bifoldable/Bitraversable, Foldable1 and real Data reflection.

The selected MicroHs base already provides the six legacy base modules which
upstream supplies only for older GHC eras: MonadIO, Identity, Classes, Compose,
Product and Sum. Do not introduce duplicate active class identities. Preserve
those original files and the unpreprocessed modified Control/Data source under
`share/doc/transformers-bootstrap/source`, along with Cabal/Setup/license data.
Keep changelog, images, module inventory and this profile document. No supported
active module or transformer backend is dropped.

Source-built cpphs1.20.9 preprocesses all24 modules using __MHS__ and the
qualified base API predicate4.19.1. This is a fixed API selection, not a GHC/base
package version or ABI claim. No fake __GLASGOW_HASKELL__ is defined. Retain the
canonical upstream MicroHs MonadTrans class branch; mtl's explicit __MHS__
quantified constraints support that choice. Full GHC class/compiled-library
registration remains future work, not an installed ABI promise.

The consumer selects this directory and the declared source-built MicroHs lib:

```sh
mhs -a -i -i. -i<transformers>/lib/transformers-bootstrap/src -i<microhs>/lib Main -oconsumer
```

The explicit module paths and -a clear ambient package selection. Installed
consumers declare their own compiler/base providers. MicroHs0.17 is an explicit
constrained test dependency, while cpphs is a production source-preparation
input. No Haskell compiler executes during production of this module artifact.

## Compatible Data and verified Generic boundary

Enable the Constant Data instance with __MHS__ in its three Data guards:
DeriveDataTypeable pragma, Data.Data import and derived Data. An explicit
`forall k. Type -> k -> Type` signature retains the upstream GHC profile's
polymorphic phantom kind; MicroHs defaults an unspecified kind to Type.
The signature follows its own Data.Functor.Const_Type provider. A focused
consumer checks Constant's constructor and its one actual stored child,
including both a phantom with no Data instance and a higher-kinded phantom.

Catalogue326 exposed a MicroHs deriver defect: it chooses dataCast1/2 by
parameter count, then instantiates a rank-polymorphic argument without the
required phantom Data dictionary. Repair the owning compiler to select casts
by the complete constructor kind, matching GHC's exact Type -> Type and
Type -> Type -> Type rule. Infer Data contexts for those cast parameters;
other kinds retain Typeable contexts and the class's normal Nothing defaults.
Keep standalone contexts explicit. This preserves Constant's Data a /
Typeable b interface rather than imposing a new Data b restriction. The
compiler's installed language check covers polymorphic reflection, ordinary
unary/binary casts and a cast between distinct constructors.

Do not enable the GHC Generic/Generic1 guards. The pinned upstream MicroHs
lib/GHC/Generics.hs explicitly calls itself a dummy module; from/to/from1/to1
call `error "MicroHs does not implement Generic yet"`. Its Deriving.hs emits
empty Generic instances. Mere parsing/deriving support would falsely advertise
working conversions. This is a verified upstream compiler limitation, not an
omitted TVP artifact or a reason to trim other transformer features. The
unpreprocessed source retains every upstream Generic branch; functioning
Generic/native GHC library/Cabal interfaces remain outstanding on #502 pending
source GHC #491 or a separately qualified provider repair under #495. GHC Safe
Haskell trust/optimization annotations are compiler-specific and are not claimed
for MicroHs; all supported functional source paths remain selected.

## Source chain and checks

Happy1.21.0 includes upstream authored Parser.Oracle/ParseMonad.Oracle, so a
source construction route exists without the old reference's generated parser
seed. It still needs real array/containers/mtl providers. mtl2.3.2 explicitly
lists MicroHs as tested and requires transformers>=0.5.6&&<0.7; this release is
the smallest currently missing portable library input. Happy1.19.5 also needs
an ErrorT-to-ExceptT port or genuine historical provider because modern mtl and
transformers removed deprecated Error/List interfaces; no compatibility is
silently assumed for that older source era.

All inventory, patching, preprocessing and complete installation precede the
artifact split. Finalization copies the source artifact. Three automatic
installed native consumers directly import all24 modules: State/Reader/RWS
scope, order and strict/lazy forcing; Writer/control effects including CPS,
error/lower-state behavior, continuation escape, Accum/Select and IO/Fix/Zip;
functor effect order, accumulation, lifted classes, Foldable1 and Constant Data.
They preserve intentional failures and compare exact result text. These are
focused installed checks, not a full upstream suite. Local work is source/AST
and evaluation only; compilation and runtime qualification belong to ordinary
automatic catalogue CI. Preserve the complete BSD3 notices and modified source.
