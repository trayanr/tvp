# Construction containers source provider

This family retains containers **0.8.1**, used by the MicroHs-hosted Happy and
Alex construction tools. The unused 0.8 construction release has been removed.
Broader containers releases and native GHC/Cabal profiles remain separate work
on #510; this construction provider supports the source GHC ladder #491 and
ShellCheck #473.

The official Hackage archive is 247,351 bytes, SHA256
`9bd0f5156306b04a799c32ff49a6129f7c8dd6ec96c6ddeb7885975ffffc9e99`.
Its hash and size agree with independent published package metadata. The
reviewed manifest covers all 31 public and 7 internal modules. Every declared
module, original source, header, Setup file, changelog, helper and BSD3 notice is
installed. The family retains Hackage release discovery.

## Features and compatibility

The complete library supplies lazy/strict Map and IntMap, Set and IntSet,
merging tactics including all four set-merge modules, Sequence/sorting, Tree,
Graph/SCC and internal/debug interfaces. It uses upstream's portable MicroHs
graph backend and actual generated MachDeps.h.

Scoped `__MHS__` patches enable Data reflection for the collections, Seq strings
and real NFData/NFData1/NFData2 interfaces through the shared MicroHs base
classes. They retain GHC Generic, Template Haskell and optimizer branches for
compatible providers. MicroHs's dummy Generic implementations and absence of
Template Haskell/OverloadedLists remain compiler/profile work on #495/#510.
Native GHC package registration is outside this construction profile.

The upstream library has base, array and deepseq dependencies, with no optional
flags, executables or upstream test suite. Its Template Haskell dependency
applies only under impl(ghc). The selected complete array-mhs provider and
MicroHs base interfaces are explicit dependencies; no Nixpkgs Haskell library
or duplicate deepseq class is introduced.

Upstream trie algorithms assume modular negation of the sign-bit prefix.
The compatibility patch uses Word arithmetic for those bit patterns and
terminal bitmap sentinels, preserving MicroHs's checked Int policy and the
original signed-key assertions. Sequence sorting also uses the qualified
MicroHs liftA repair, which implements the operation through pure and
applicative application.

## Build and installed checks

Inventory, original-source preservation, compatibility patches, preprocessing
with declared source-built cpphs 1.20.9, and complete installation precede the
artifact split. Finalization copies and checks the source artifact. The
installed source-path manifest retains the actual array and MicroHs roots;
these denote Haskell source interfaces rather than an ELF ABI or stock deepseq
package version. The inspected base API predicate 4.19.1 describes interfaces,
not a fabricated compiler identity.

Three focused automatic checks preserve maps/signed keys, sets/merging and
graph/sequence/tree behavior, reflection, strings, strictness and deep
evaluation. They compile actual installed modules through explicit roots.
Buildbot owns compiler execution and signed publication; local source and
no-build evaluation checks do not claim runtime success.
