# Complete MicroHs pretty source profile

This family packages the real pretty library as the missing supported debug
consumer prerequisite for Happy #501, the GHC source ladder #491 and primary
ShellCheck source migration #473. Refs #512, #501, #491, #473. Keep the existing
primary claim. Historical pretty releases and native GHC/Cabal profiles remain
outstanding on #512 rather than being marked broken without individual evidence.

The official pretty 1.1.3.6 archive is 35483 bytes with SHA256
`eb12cc23cbaf7d3f3e2a5e804e2e0ddb2a2d98d3ad456617d1b87fd3951d66e8`.
The independently published all-cabal-hashes metadata agrees. The actual Cabal
version is 1.1.3.6; its source-repository tag field still says 1.1.3.5 and is not
used to identify this archive. There is one library, six exposed modules, no
private source modules, no flags and no executables. All six modules are retained:

- Text.PrettyPrint and Text.PrettyPrint.HughesPJ;
- Text.PrettyPrint.Annotated and its HughesPJ module;
- both corresponding HughesPJClass interfaces.

## Features and exact compiler scope

| Interface | Effective profile |
| --- | --- |
| Unannotated documents | Complete construction, structural combinators, layout choice, renderStyle/fullRender and document Show/Eq |
| Rendering modes | PageMode, ZigZagMode, LeftMode and OneLineMode |
| Annotated documents | Complete annotation/span rendering, annotation functors, structural and general rendering interfaces |
| Pretty classes | Both class families, standard instances and client-defined instances |
| IsString, Semigroup and Monoid | Enable the existing compatible upstream instances under explicit __MHS__ guards |
| NFData | Real upstream instances through MicroHs' existing shared Control.DeepSeq class |
| Public Style/Mode/TextDetails Show/Eq | Enable the portable deriving separately from the grouped GHC Generic deriving |
| GHC Generic conversion | Preserve upstream GHC branches; pinned MicroHs conversion methods are dummy errors, so functioning Generic/native-GHC profiles remain on #495/#512 |
| GHC/Cabal registration | Separate future profile on #512; this source construction output does not claim a GHC ABI or registered package database entry |

The Cabal library names base, deepseq and ghc-prim. The complete active MicroHs
source needs the base classes and NFData already provided by the declared
source-owned MicroHs provider. The GHC.Generics import is used only by the
GHC-guarded Generic deriving; keep that import under its real compiler guard.
No fabricated GHC version selects incompatible code. Separately select the
compatible modern Semigroup/Monoid and Prelude operator interfaces under __MHS__.
MicroHs' existing base and ByteString modules share the NFData class; do not
introduce a duplicate stock deepseq class or claim complete deepseq API coverage.

The upstream QuickCheck test suite and criterion benchmark are independent
opt-in acceptance/performance work; their complete authored sources are retained
for future explicit qualification, and they are not required production features.
The original source comments, README and changelog are retained. Generated
Haddock pages require a future qualified GHC/Haddock profile.

## Production and automatic installed checks

Verify the complete module/API inventory, preserve original reconstruction
sources and notices, apply the narrow compatibility patch, preprocess each
module with declared source-built cpphs, and install all six modules before
the artifact split. Finalization copies the source artifact. No Haskell compiler
runs during production. The source-path file records and retains the actual
MicroHs base-module root; runtime dependency here denotes a Haskell source
interface relationship.

Three small automatic native consumers use only installed pretty and declared
MicroHs module roots, clearing ambient package lookup. They cover layout/modes,
annotated spans/classes/deep evaluation, and the exact recursive render/nest/
vcat/text interface from Happy 1.21.0's debug GLR stack display. This last check
qualifies pretty's future consumer interface; complete generated Happy parser
execution remains part of #501. Expected stdout is pretty-layout-ok,
pretty-annotated-class-ok and pretty-glr-debug-ok respectively. Compilation and
execution belong to ordinary automatic catalogue CI, with signed publication
required before merge. No full upstream suite is selected by this profile.
