# Native Happy 1.19.12 from authored release sources

This is the complete source era needed by GHC8.8.4's four shipped parsers, whose
headers identify Happy1.19.12. It advances #501/#491 toward primary #473 in the
held Haskell draft. Earlier native and MicroHs Happy providers remain independent.

## Source ownership

The official upstream tag owns commit
`3ea1aa76d9a2e87f23fde830b1e42d62e20c3f4c`:
https://codeload.github.com/haskell/happy/tar.gz/3ea1aa76d9a2e87f23fde830b1e42d62e20c3f4c,
171,965bytes, SHA256
`493472915b50ee2b41d6c4f110498931faba22dfca71b2e385c43bae8a92c20d`.
It supplies both authored `.ly` grammars and all three raw runtime templates.

Official Hackage comparison archive:
https://hackage.haskell.org/package/happy-1.19.12/happy-1.19.12.tar.gz,
183,254bytes, SHA256
`fb9a23e41401711a3b288f93cf0a66db9f97da1ce32ec4fffea4b78a0daeb40f`,
independently matched against all-cabal-hashes. All124 common files are
byte-identical to the Git release; production checks that correspondence again.
Hackage omits the authored grammars and raw templates. Its archived parsers
identify Happy1.19.10, and are retained only as comparison/provenance data. They
are never compiled or treated as the native1.19.12 fixed point.

## Complete procedure and feature matrix

The release changed from custom Setup.lhs to Simple Setup.hs and a separate
gen-happy-sdist template producer. The new complete builder follows that source
boundary. No older builder is imported or patched blindly.

| Interface | Coverage |
| --- | --- |
| Native compiler | Qualified source-built GHC8.0.2 with real base4.9.1.0, array0.5.1.1 and containers0.5.7.1. Declared native mtl2.2.2 supplies Writer, ExceptT and ReaderT through its private GHC package DB. GMP6.3.0 matches the compiler RTS ABI. |
| Source generation | Existing MicroHs Happy1.19.5 generates both authored grammars before any native compilation. Two native generations use the new generator's complete runtime templates and must agree byte-for-byte. |
| Ordinary parsers | Function/array, strict, monadic/custom lexer, multiple/partial entry points, precedence/associativity, parameterized rules, attributes, conditions and inherited/synthesized fields. |
| Targets and diagnostics | Portable, GHC, unsafe-coerce and debug targets; all five DEBUG developer diagnostics, custom template directory, output/magic names and info files. |
| GLR | Tree/decode/filter/label modes, ambiguity/duplicates, split data files, header/trailer handling, error/EOF and portable/GHC debug traces. |
| New era interfaces | Pretty grammar output, typeclass-constrained monadic lexer and rank-n nonterminals. The small_base Cabal flag is now explicitly deprecated and does nothing. |
| Templates | Original gen-happy-sdist's13 variants plus the supported portable GLR debug suffix omitted by upstream's installation matrix. Source-built cpphs1.20.9 runs its real macro/line-pragma procedure. All13 release variants must match Hackage modulo blank/source-location lines only. |
| Documentation | Original XML/CSS/build sources, substituted manpage, all examples/test fixtures, source/compiled-generation manifests, template correspondence and BSD2 license. |

All supported parser features coexist in the default executable. There is no
Coq backend or Coq CLI option in this release. Native compilation enables DEBUG
and the original CPP/MagicHash/FlexibleContexts interfaces, with real dependency
version macros. GHC8 module parallelism uses NIX_BUILD_CORES; the successive
parser generations retain their necessary ordering. Static Haskell linking keeps
GHC/mtl as build providers and GMP as the explicit runtime library.

Rendered HTML documentation remains outstanding on DocBook XSL #514 and XML4.2
DTD/catalog #515. PDF/DVI/PS also needs dblatex/TeX #516. Upstream's Windows
CHM/HxS tools hhc/Hxcomp are unavailable on x86_64 GNU/Linux. These restrictions
are documented feature work, not a claim that the broader Happy issue is done.

## Automatic installed checks

Three bounded suites cover ordinary, GLR and attribute behavior. They retain all
backend modes and developer diagnostics, verify the native two-generation fixed
point, and exercise pretty/custom-template output plus representative upstream
typeclass/rank-n fixtures. GLR debug consumers use the compiler's real pretty
package; no miniature replacement library is supplied to the production tool.

The ordinary suite regenerates all four official GHC8.8.4 parser inputs with
`-agc --strict` and compares their shipped products. The only permitted
normalization removes blank/source-location lines; differences are never waived
by checking a version string. Official GHC8.8.4 source archive SHA256:
`f0505e38b2235ff9f1090b51f44d6c8efd371068e5a6bb42a2a6d8b67b5ffc2d`.
No GHC8.8.4 compiler or full upstream suite is built by these focused checks.

Compilation and documentation/source installation belong to the artifact.
Finalization copies it, creates the runtime data wrapper, substitutes installed
manpage paths and repairs/validates executable runtime paths. Test-only changes
retain production outputs. Installed runtime, fixed point and strict regeneration
must be qualified by the automatic catalogue run for the exact candidate.
