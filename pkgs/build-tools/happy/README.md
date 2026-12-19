# Authored-source Happy construction

This family advances Happy #501, the GHC source ladder #491 and primary
ShellCheck source migration #473. Both required source eras share one family:

| Release | Archive bytes | SHA256 | Authored/full compiler modules |
| --- | ---: | --- | ---: |
| 1.19.5 | 159280 | 62f03ac11d7b4b9913f212f5aa2eee1087f3b46dc07d799d41e1854ff02843da | 16/18 |
| 1.21.0 | 173506 | c7b0d80c475798be0f735b0f97d77839be5fd042294455b0100b307b389ca067 | 23/25 |

Official Hackage archives match the independent all-cabal-hashes records.
Each Cabal version and complete authored source inventory is checked. The old
archive's dist-generated parsers are removed before construction and excluded
from preserved authored reconstruction material. No external generated parser,
compiler binary, replacement collection/monad library or GLR stub is an input.

## Source chain and effective features

Happy 1.21.0 contains the upstream authored Parser.Oracle/ParseMonad.Oracle
bootstrap introduced by commit fcaca240b9db8525e660fc1452a122b847456dbb, included
in release commit 77850fb7a32b9a604dc13445a3c323326bf6fa46. The first construction
pass selects that parser without HAPPY_BOOTSTRAP. It generates both authored
grammar inputs, then builds the complete generator. That complete executable
regenerates both inputs and builds the installed complete generator again.
The Oracle's temporary attribute-parser limitation is not an installed limit.
All real GLR backend source is retained even during Oracle construction.

Version 1.19.5 uses this declared source-built 1.21 executable to generate its
two parser modules, builds its first complete executable, regenerates its own
parser sources and builds the installed second generation. Each era has a
complete independent builder; neither imports the other's procedure.

| Feature | Effective default |
| --- | --- |
| Ordinary/function and array parsers | All upstream interfaces retained |
| Monadic, parameterized, partial and multiple entry points | Enabled and represented by the installed consumer |
| Strict and debug parsers | Enabled; portable generated consumers compiled in automatic CI |
| GLR | Real tree/filter/label modes, ambiguous alternatives, duplicate values, errors and EOF checks |
| Portable GLR debug | Enabled with the real pretty source provider and actual trace assertion |
| Attribute grammars | Complete final frontend; inherited/synthesized rules and conditions checked |
| GHC/coerce/optimized targets | All generation modes/templates retained and source generation checked; target execution needs the later native GHC provider on #491 |
| Generator developer diagnostics | All five dump modes enabled; old DEBUG dependencies repaired and exercised |
| Pretty grammar output | Upstream 1.21-only interface retained; not invented for 1.19.5 |
| Templates | Three authored unified files in 1.21; all thirteen old Setup variants plus its missing portable GLR debug variant |
| Documentation | Source XML/CSS, examples/tests/notices preserved; installed manpage bound during finalization |

The old source uses the removed ErrorT API. A narrow port uses the equivalent
ExceptT interface already used by upstream 1.21. Its debug GLR template imports
an unshipped Pretty module, omits System.IO and lacks the modern Applicative
superclass. Backport the actual upstream 1.21 interfaces. Its supported portable
debug mode selects GLR_Lib-debug, which old Setup fails to install; produce that
fourteenth template rather than disabling the mode. Old generator DEBUG also
needs upstream LR-item Show instances and removal of unused System.IOExts.
These are owning Happy repairs, without substituting providers or assertions.

Catalogue345 exposed a separate source-syntax compatibility boundary in the
1.21 Oracle build. MicroHs always enables record-dot syntax: its lexer reads
`.nl` as a selector, then its typechecker tries a composition fallback after
the original grouping has already been lost. The valid Haskell chain
`str (unlines ...) .nl` consequently supplies a function where str needs a
String. Its TypeCheck.hs fallback explicitly notes this fixity limitation.

Space the actual composition operators in both eras' ProduceGLRCode and Lexer
sources. The complete compiler-source audit identifies 17 affected compact-right
sites in 1.19.5 and 16 in 1.21.0; harmless left-adjacent operators, qualified
module names, strings, comments and intentional `(.)` references stay intact.
No fmap, record selector, compiler flag, backend or semantic operation changes.
The existing GLR consumers now provide pragma/non-pragma headers in all four
modes, with the module declaration only where 1.21 supports stripping it. They
require both header parts in the emitted data module and retain every original
ambiguity/error/EOF/debug assertion. Runtime qualification awaits the new CI head.

Catalogue348 passes MicroHs's complete language/native/fixed-point checks and
the Happy1.21 representative, then reaches Happy1.19.5 in the normal full phase.
Its first complete generation fails because the historical parser monad uses
ReaderT over Either String, while its three explicit fail calls require the
removed Either MonadFail instance. Add an owning failP operation implemented
with ReaderT/Left, following modern Happy's failure mechanism. Replace the three
calls in ParseMonad's consumers: both authored grammar inputs and the lexer.
Preserve the bare attribute error, parser line prefix and lexical line/message
exactly. Both freshly generated generations inherit the authored-input repair;
no generated parser is patched and no global instance is added. The existing
old ordinary check now requires nonzero parser/lexer/attribute failures with the
original diagnostics, alongside every existing consumer/regeneration assertion.

Catalogue349 reaches the next old-source compatibility issue: Grammar's
attribute-rule arity validation uses when through an obsolete Writer re-export.
Modern mtl2.3.2 omits that re-export, and modern Happy explicitly imports when
from Control.Monad. Add the same direct import to old Grammar. The validation
condition, error message, complete attribute handling and all installed checks
remain unchanged; no provider re-export or dummy validation replaces the call.

MicroHs enables supported language extensions by default and rejects most -X
switches, so do not pass invented GHC flags. Explicit __MHS__ and the inspected
base API 4.19.1 predicate select compatible source interfaces. HAPPY_BOOTSTRAP is
used only for complete 1.21 stages; DEBUG enables the old developer diagnostics.
No fabricated GHC version selects target-specific source. Unified new templates
are installed unchanged so their target choices remain available.

## Providers, installed sources and output boundary

Declare the real source-built MicroHs 0.17, cpphs 1.20.9, array-mhs, containers,
mtl, its actual transformers provider and pretty. The same source-built cpphs
is explicitly selected for any MicroHs pragma-driven second preprocessing pass.
Compile native C using the owned base GCC and the declared MicroHs runtime;
its default imath arbitrary-precision Integer support remains enabled. The -z
flag compresses the combinator image, not its arithmetic or library features.

Retain complete compiler sources, fresh raw parser sources, authored grammar
inputs, generated C and actual Haskell provider roots. Runtime library metadata
for those roots denotes source interfaces for compiler/generated consumers;
native ELF finalization uses its own base/runtime search contract. The source
roots are recorded in share/happy/source-paths and kept in the output closure.

Paths_happy provides truthful version metadata, Cabal's happy_datadir override
and a base-only POSIX executable-relative default data path. It does not borrow
MicroHs' private partial filepath helper or embed an artifact data directory.
All preparation, compilation and installation precede the artifact split.
Finalization copies the artifact, binds the manual to final output paths,
strips/repairs the native executable and checks the installed tree.

## Focused automatic qualification and outstanding profiles

Three installed checks per release cover ordinary generation and execution,
real GLR modes and attribute grammars. The ordinary check also regenerates both
installed grammars with the final executable and compares the raw source inputs,
then executes the developer dump flags. GHC/coercion targets are emitted and
checked without pretending MicroHs can execute GHC primops. All compilation,
execution, signed publication and worker/resource handling belong to ordinary
automatic tvp/catalogue CI. No local build or full upstream suite is selected.

Rendered HTML requires the missing DocBook XSL stylesheets (#514) and exact
DocBook XML 4.2 DTD/catalogs (#515). PDF/DVI/PS additionally need dblatex/TeX
providers (#516). Source XML/CSS and the standalone manpage remain available.
CHM/HxS specifically require Windows hhc/Hxcomp, outside this native Linux
profile. These documentation scopes remain actionable on #501; this subset
does not close the broader issue. Historical GHC6.2 target compatibility and
native GHC/Cabal construction remain #491 work, independently of generator
functionality. Keep the primary #473 claim and eventual ShellCheck production
and development source-toolchain switch open.
