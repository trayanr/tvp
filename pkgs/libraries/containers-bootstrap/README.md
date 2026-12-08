# Complete MicroHs containers source profiles

This construction family supplies the real containers library for Happy #501,
the GHC source ladder #491 and primary ShellCheck source migration #473. Issue
#510 tracks this prerequisite and broader containers releases/profiles. Both
modern MicroHs-aware releases share the PR; historical 0.1–0.7 and the native
GHC/Cabal profile remain outstanding, not falsely marked broken. A prerequisite
subset can unlock the primary issue without closing that broader work.

| Release | Archive bytes | SHA256 | Public/internal modules |
| --- | --- | --- | --- |
| 0.8 | 222196 | b1c1127ff57b6f844d0b30cea54a62c01ca146a49ed4953485be1af389a94bd8 | 27/8 |
| 0.8.1 | 247351 | 9bd0f5156306b04a799c32ff49a6129f7c8dd6ec96c6ddeb7885975ffffc9e99 | 31/7 |

Official Hackage downloads and independent published package hashes agree.
Each source era has a complete builder and a literal reviewed module manifest.
The newer source layout consolidates internal strict helpers and adds four
Set/Map-with-Set merge modules. Every declared public and private module is
installed; no generated parser/collection shim replaces upstream source.

Select exact releases through `canonical.containers-bootstrap_0_8` and
`canonical.containers-bootstrap_0_8_1`. The normal package selector
`containers-bootstrap_0_8` follows the newest release in the 0.8 line.

Cabal declares one library with base, array and deepseq dependencies; no flags,
executables or upstream test suites. Template Haskell dependencies apply only
under impl(ghc), so do not apply to the official MicroHs path. Preserve the BSD3
license, copyright notices, original source, header, Setup, changelog and helper.

## Features and exact compatibility scope

| Integration | This profile |
| --- | --- |
| Map/IntMap and Set/IntSet | All lazy/strict/default interfaces, merging tactics, internal and debug interfaces |
| New set merging | All four 0.8.1 modules, separately exercised where that source API exists |
| Sequence, sorting, Tree, Graph/SCC | Complete public interfaces, using upstream's portable MicroHs graph backend |
| Deep evaluation | Actual NFData/rnf, NFData1/liftRnf and NFData2/liftRnf2 instances with the shared MicroHs base classes |
| Data reflection | Enable Map, Set, IntMap, IntSet, Seq, SCC, Tree, PostOrder, ViewL and ViewR services through scoped __MHS__ guards |
| Sequence strings | Enable upstream IsString(Seq Char), supplied by the existing Data.String class |
| Pattern synonyms and word size | Official __MHS__ path with the actual declared provider's generated MachDeps.h |
| Generic/Generic1 conversion | Pinned MicroHs has dummy conversion implementations that raise errors; broader compiler/profile work remains on #495/#510 |
| Template Haskell | Unsupported by the selected compiler; remains GHC-profile work on #510 |
| Overloaded lists | Pinned compiler has no OverloadedLists/IsList/fromListN support or GHC.Exts provider; remains compiler/profile work on #495/#510 |
| GHC optimizer/primitive/ST graph branches | Keep upstream GHC guards; no fake GHC macro selects incompatible compiler implementations |
| Native GHC library/Cabal registration | Separate future profile on #510; no GHC ABI or GHC trust claim |

The portable Data bodies use existing Data.Data/Typeable interfaces and preserve
upstream abstraction through fromList-based reflection. All manual dataCast1/2
methods already bind their ranked witnesses explicitly, matching the earlier
MicroHs dictionary repair. The patches separate these compatible integrations
from GHC Generic/TH/Exts imports instead of disabling an entire grouped guard.

## Explicit providers and artifact split

The declared array dependency is the full source-owned array-mhs provider,
validated on master in PR507. The declared MicroHs 0.17 provider supplies both
the actual MachDeps.h and Control.DeepSeq/Control.DeepSeq.Class interfaces.
These are the exact active containers deepseq imports. Base ByteString and
other modules already use this NFData class; a separately imported stock
deepseq class would be incompatible. This does not claim that MicroHs provides
the complete stock deepseq 1.5 package API or a registered Cabal dependency.

Record both actual provider source roots in the installed source-path file,
retaining them in the output closure. This runtime-library relationship denotes
Haskell source interfaces, not an ELF ABI. The same declared compiler performs
installed qualification. Explicit roots and -a/empty-i exclude ambient package
lookup. The compatible base API predicate 4.19.1 describes inspected interfaces,
not the MicroHs compiler version or a fabricated GHC package identity.

Inventory, original-source preservation, portable patches, preprocessing with
declared source-built cpphs 1.20.9, and complete installation precede the artifact
split; finalization copies the source artifact. No Haskell compiler executes
during production. Three automatic consumers per release exercise maps,
sets/merging and graph/sequence/tree behavior, reflection, strings, strictness
and actual deep-evaluation interfaces. Buildbot owns execution and publication;
no ad hoc local build or broad upstream suite is part of this qualification.

## Signed-key and sorting compatibility

Catalogue340 compiled the 0.8.1 consumers but the IntMap and IntSet signed-key
checks raised arithmetic overflow. MicroHs deliberately checks signed Int
arithmetic; upstream trie algorithms assume modular negation of the sign-bit
prefix. Use Word arithmetic for those bit patterns and for the lowest-bit mask
in fromRange. Version 0.8 also needs a modular prefix predecessor in withoutKeys.
Portable bitmap scans advance beyond maxBound only to construct an unused
terminal sentinel; keep that increment modular as well. GHC's fast scan branch
and MicroHs' checked Int policy stay intact. The original signed-key assertions
remain, with additional withoutKeys, extreme-range and strict-fold coverage.

Sequence sorting exposed an independent MicroHs Control.Applicative defect:
the containers State instance defines fmap through liftA, while that provider's
liftA called fmap again. The same PR repairs the owning provider to use pure
and applicative application, with a direct language regression. Keep both
containers sorting assertions. The new head requires automatic runtime checks
and signed publication before either compatibility repair is qualified.
