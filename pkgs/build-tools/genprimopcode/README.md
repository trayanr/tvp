# GHC primitive-operation generator

This family builds the complete authored `genprimopcode` from the official
GHC6.2.2 source bundle. The catalogue version6.2.2 identifies that bundle, whose
`ghc/VERSION` supplies the exact version. The utility has no independent version
declaration or `--version` command; retain its original CLI, including rejection
of unsupported options.

The official archive is
https://downloads.haskell.org/~ghc/6.2.2/ghc-6.2.2-src.tar.bz2,
5,406,427bytes, SHA256
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
The complete tool source consists of `Main.hs` and `Makefile`. The GHC root
`ghc/LICENSE` is the applicable BSD3 license. Keep both authored files, the
bundle VERSION, the matching `PrimOp.lhs` consumer, the actual `primops.txt.pp`
table and `MachDeps.h`, alongside the prepared compiler module, generated C,
source inventory and notices in the installed output.

## Construction and interfaces

The actual source-built MicroHs0.17 compiler compiles the authored Main module
against the complete declared Parsec2.1.0.1 modules. Source-built cpphs1.20.9
preprocesses it; the selected TVP GCC driver links it with the real MicroHs
runtime. The compatibility patch uses modern hierarchical imports and spaces
ordinary function composition. The original parser, sanity checks and all
generators are retained. No fabricated GHC macro, Haskell98 shim, parser
replacement, archived generated compiler source or new binary compiler seed
enters this construction.

All original commands remain available:

| Interface | Enabled behavior |
| --- | --- |
| `--data-decl` | Original complete constructor declaration and ordering |
| `--has-side-effects`, `--out-of-line`, `--commutable`, `--needs-wrapper`, `--can-fail` | Complete attribute switches with defaults and per-primop overrides |
| `--strictness`, `--usage` | Original arbitrary Haskell expressions and default behavior |
| `--primop-primop-info` | All Dyadic, Monadic, Compare and GenPrimOp categories and type information |
| `--primop-tag`, `--primop-list` | Original tags, ordering and complete primop list |
| `--make-haskell-wrappers` | Original names, arities and compiler wrapper generation |
| `--make-latex-doc` | Complete section, description, type, name encoding and option documentation |
| Input language | Real Parsec2 committed choice, comments, sections, nested braces, type variables/applications/arrows/unboxed tuples, attributes and end sentinel |
| Sanity and failures | Original default/override checks, category/type checks, CLI errors and parser diagnostics |

There are no utility-specific Cabal feature flags or optional libraries in this
source era. LaTeX generation produces source text; a TeX renderer is a downstream
consumer, not a disabled generator feature. Upstream deliberately excludes
`seq#`, `tagToEnum#`, `par#`, `parGlobal#`, `parLocal#`, `parAt#`, `parAtAbs#`,
`parAtRel#` and `parAtForNow#` from wrappers. Preserve that exact upstream scope;
all other generators retain those primitive operations.

The native executable takes its table on stdin and does not search for an
ambient GHC. Installed compiler sources retain their explicit Parsec/MicroHs
module roots in `share/genprimopcode/source-paths` for reconstruction. These
are Haskell source providers, not an assertion of a native GHC package ABI.
Compile and install before the artifact split; only copying, stripping, RPATH
and path checks belong to finalization. Installed tests depend on the final
package and do not enter either production stage.

## Qualification and consumer follow-through

Three focused checks exercise generated interfaces, original failures, and the
actual bundled GHC primitive-operation input. The reference input is preprocessed
using the selected C toolchain's actual target sizes and its matching authored
MachDeps header. Generated GHC compiler fragments and wrappers need the matching
native GHC consumer to compile; keep that qualification on #491 rather than
substituting fake GHC primitive modules.

Current qualification targets native x86_64 GNU/Linux. Other architectures need
their own selected compiler/platform validation. This prerequisite is #524 under
the original #473 claim. After validation, GHC #491 must use this actual source
tool with the landed hsc2hs, Alex and Parsec providers and continue its real
compiler/library/runtime chain. ShellCheck production and separately selectable
development profiles must adopt the completed source GHC provider as it lands.
