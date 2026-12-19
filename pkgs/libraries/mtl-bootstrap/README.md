# Complete mtl classes for the MicroHs source floor

This is the deliberate mtl-bootstrap2.3.2 source-module profile, the next actual
input for Happy's authored parser route #501 on the GHC ladder #491 and primary
ShellCheck source/development migration #473. Issue #504 retains the later
GHC-compiled library/Cabal interfaces. No additional compiler binary seed or
substitute monad library is introduced.

Official source: https://hackage.haskell.org/package/mtl-2.3.2/mtl-2.3.2.tar.gz
(25,392 bytes), SHA256
`3f9aa94facd3927a2a0f18968bfc3200b6a48ab5112ed0c7ec34c53785fd64b6`.
Independent official downloads and published package hashes agree. Cabal version
2.3.2, BSD3, one library, no flags, optional dependencies, executables or upstream
test suite. Requires base>=4.12<5 and transformers>=0.5.6<0.7; upstream explicitly
lists MicroHs0.14.15.0 among tested compilers.

## Features and installed interfaces

Install all24 public modules under `lib/mtl-bootstrap/src`. Reader/State/Writer/RWS
classes and facades, default/lazy/strict State, default/lazy/strict/CPS Writer and
RWS, Cont/Error/Except/Identity/Trans, Accum/Select and their public lifting helpers
and Product-class instances are present. All variants coexist and remain separately
importable; CPS is unconditional upstream functionality. Preserve the complete
unpreprocessed Control tree, mtl.cabal/Setup/license, README/changelog and module
inventory under `share/doc/mtl-bootstrap`, with the BSD3 license also installed
under `share/licenses/mtl-bootstrap`.

The actual source-owned transformers0.6.3.0 profile is a declared production and
installed source dependency. `share/mtl-bootstrap/source-paths` records its exact
module directory, retaining that provider in the output closure. This runtime
library relationship describes Haskell sources and does not claim an ELF or
GHC package ABI. Consumers select the installed provider rather than ambient
compiler package databases. The source-built cpphs1.20.9 preprocessor is a declared
production tool; MicroHs0.17 is an explicit test-only compiler.

Only Cont.Class uses CPP. Preprocess every module with __MHS__ and the fixed
transformers0.6.3 API predicate. Retain the upstream monokinded ContT instance and
the quantified `forall m'. Monad m' => Monad (t m')` lifting constraint, which
upstream deliberately requires for MicroHs even with transformers0.6. Do not define
a fake GHC macro or remove that constraint. The compatible MicroHs base API is
4.19.1, a source-construction qualification rather than a GHC/base package version.
No source compatibility patch is currently required.

An installed consumer uses explicit source roots:

```sh
mhs -a -i -i. -i<mtl>/lib/mtl-bootstrap/src -i<transformers>/lib/transformers-bootstrap/src -i<microhs>/lib Main -oconsumer
```

The -a and empty -i selections clear ambient package/source lookup. The focused
consumers check that the recorded source path matches the declared provider.
GHC/Cabal library registration and Safe Haskell trust require a separately
qualified compiler profile and remain on #504/#491. Deprecated ErrorT/ListT were
removed upstream; do not claim that current mtl alone builds stock Happy1.19.5.
That source era needs its tracked compatibility port or historical provider.

## Artifact split and checks

Inventory, source preservation, preprocessing and complete installation precede
the artifact split. Finalization copies the source artifact. No Haskell compiler
executes during production. Three automatic installed native consumers collectively
import all24 modules and exercise class-polymorphic state/reader/RWS behavior,
strict/lazy/CPS writers and errors, and continuation/Accum/Select/Product lifting.
AccumT's MonadWriter deliberately lifts the inner writer rather than exposing
the accumulation as writer output. Keep that documented behavior and meaningful
effect/order/forcing assertions intact.

Local verification is source/AST/evaluation only. Compilation, installed execution
and signed NAS publication belong to the ordinary automatic tvp/catalogue run;
no extra catalogue or broad upstream suite is launched by this profile.
