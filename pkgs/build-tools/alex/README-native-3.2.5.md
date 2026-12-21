# Native Alex 3.2.5 for the GHC 8.8.4 source route

This is the directly needed Alex #549 prerequisite for GHC #491 and primary
ShellCheck #473. The complete Haskell route remains held in PR548; broader Alex
releases and compiler profiles remain open. No earlier native/MicroHs provider is
replaced or selected through an advancing alias during construction.

## Verified source and exact era

Official Hackage archive:
https://hackage.haskell.org/package/alex-3.2.5/alex-3.2.5.tar.gz,
108,531bytes, SHA256
`b77c8a1270767c64e2adb21a6e91ee7cd904ba17edae17bc20fd03da5256e0e3`,
independently matched against all-cabal-hashes. This archive owns both authored
`.boot` grammars and both raw runtime template sources. Archived Parser.hs,
Scan.hs and preprocessed templates remain comparison/provenance only.
The archived scanner still has3.2.4-era import placement. It is not a full-text
expectation for the fresh3.2.5 emitter; both native generations and installed
regeneration must agree exactly, independently of that older archived product.

All four GHC8.8.4 scanners have runtime kernels matching the3.2.4/3.2.5 template
era, but their emitted import blocks distinguish3.2.5 from3.2.4. This chooses an
exact source-backed release rather than accepting a generator version bound.
The fourth scanner is Cabal's boot/Lexer.x, whose generated product is
Cabal/Distribution/Fields/Lexer.hs. Full table/kernel agreement still requires
the automatic installed regeneration checks, with no version-based waiver.

The official3.2.5 tag is commit
`40d23409acf619c060d7c06f09f1ac5c9062d959`; its source-owned
gen-alex-sdist/Main.hs specifies cpphs hashline=False, locations=True, ansi=False
and macros=True. The Git archive is reference evidence only; Hackage owns every
production source input. Its SHA256 is
`89a0de5d23abdf4ccd939256bd5da189a00d066fd489ad29f51cd6c3d9033a04`.

## Complete source procedure

This release changed to Simple Setup.hs, authored `.boot` grammar inputs and a
separate distribution-template producer. Its complete era builder does not
import the older custom-Setup3.1.3 procedure.

Qualified Happy1.19.12 regenerates Parser.y.boot and qualified Alex3.1.3
regenerates Scan.x.boot before any native compilation. Source-built cpphs1.20.9
reconstructs all15 templates from raw sources and strictly compares them with
the original release modulo blank/source-location lines. Original Setup/Cabal
then constructs two complete native generators using GHC8.0.2; both native
scanner generations must agree byte-for-byte. No archived generated Haskell
enters compilation.

| Interface | Default coverage |
| --- | --- |
| Generator targets | Portable and GHC packed, debug variants, predicate-free GHC template, info files, custom template/data-directory overrides and original diagnostics. |
| Wrappers | All10 basic, strict/lazy ByteString, position, monadic, user-state and gscan variants. Monadic ByteString input retains this era's actual four-field state. |
| Lexer behavior | Unicode/Latin1, source %encoding, configurable tab size, longest match, rule priority, start codes, left/right contexts, user predicates and custom input. |
| Types | Explicit %token/%action and typeclass-constrained outputs, including overloaded wrappers. |
| Providers | Actual bundled base/array/containers/directory from qualified GHC8.0.2 and matching GMP6.3.0; Happy1.19.12, bootstrap Alex3.1.3 and cpphs1.20.9 are explicit independent build providers. QuickCheck was removed from production upstream in3.2.4 and is not substituted or vendored. |
| Source/docs/license | Authored grammars, original generated comparison data, raw/reconstructed templates and manifests, examples/test fixtures, XML/CSS/build sources, substituted manpage, README/changelog and BSD3 license. |

The small_base profile is mandatory for GHC8.0.2's actual split-library ABI.
The alternate old monolithic-base interface is incompatible with this compiler;
broader older-compiler qualification remains on #549. Rendered HTML still needs
DocBook XSL #514 and XML4.2 DTD/catalog #515; PDF/DVI/PS also needs #516. Those
features remain outstanding. GHC8/Cabal module compilation uses NIX_BUILD_CORES;
the successive source generations retain their required ordering.

Compilation/source installation belong to the artifact. Finalization copies it,
adds the runtime wrapper/data override, substitutes manpage paths and repairs
executable runtime paths. Static Haskell linking keeps the compiler/generators
as build providers and GMP as the explicit runtime library.

## Focused automatic installed checks

Three bounded suites exercise every wrapper and target, real lexer semantics,
new typed/encoding/tab interfaces, native scanner fixed point and fresh parser
generation. The GHC lexer suite strictly regenerates all four GHC8.8.4 products
with the original GHC/Cabal flags. Only blank/source-location lines are normalized;
there are no archived scanner seeds or conditional agreement waivers. A few small
upstream fixtures are executed directly, without running a full upstream suite.
Runtime, source fixed point and signed publication require exact-candidate CI.
