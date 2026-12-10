# Alex through an authored scanner

This source construction profile provides the complete Alex 2.1.0 generator
needed to regenerate GHC 6.2.2's authored `Lexer.x`. It advances
[#519](https://github.com/trayanr/tvp/issues/519), the GHC source ladder
[#491](https://github.com/trayanr/tvp/issues/491), and the eventual ShellCheck
source/development migration [#473](https://github.com/trayanr/tvp/issues/473).

The official archive is
https://hackage.haskell.org/package/alex-2.1.0/alex-2.1.0.tar.gz:
67,619 bytes, SHA256
`0b9c1246ca6ef27df4bfcb16d13cf7525d943ba2edc897d628605e1c9bd7d58b`.
Version, size and hash independently match all-cabal-hashes. Alex's BSD3 license
and public-domain template notices are preserved, alongside the independent
scanner's BSD3 license and attribution.

## Source chain and profile

The archive's generated `src/Parser.hs` and `src/Scan.hs` are deleted before any
compiler stage or reconstruction tree is prepared. Happy's declared source-built
provider regenerates the parser from `Parser.y`. The first Alex generation uses
the independently authored 23-rule scanner documented in
[bootstrap/README.md](bootstrap/README.md), consumed unchanged from the declared,
hash-pinned Andrea Bedini reference archive rather than a local code copy.
It contains handwritten regular
expression combinators, not generated DFA tables. It regenerates `Scan.x`; the
installed complete generator is compiled using that fresh scanner. Its own
regeneration and an installed regeneration check establish the scanner fixed
point. Source inspection alone does not establish that runtime result.

All 16 complete compiler modules use declared MicroHs 0.17, real array-mhs and
containers source providers, and source-built cpphs for stage preprocessing.
The old owning monads gain real Functor/Applicative instances; actual modern
exception/map/array interfaces replace obsolete selections. Two exact composition
operators are spaced for MicroHs's record-dot parser. No reference array/map shim,
release-generated scanner, extra binary compiler seed, fake GHC version macro,
blanket hardening removal or resource-driven release omission is used.

The native binary locates its data directory beside its own canonical executable;
`alex_datadir` and upstream `--template` remain explicit overrides. Production
installs the full generator, eight templates/wrappers, authored grammars,
reconstruction sources, compiler modules, generated scanner evidence, original man
page and notices before the artifact split. Finalization copies artifacts and
repairs native output paths independently of installed consumer checks.

## Feature inventory

| Upstream interface | Construction profile |
| --- | --- |
| CLI | All published output/info/template/debug/GHC/help/version options |
| Character model | Complete upstream 8-bit/Latin1 range; this era is not a Unicode/UTF8 generator |
| Regex/scanner | Longest match, earlier-rule tie breaking, macros, set operations, repetition, skips, start codes, left/right contexts and user predicates |
| Wrappers | All four basic, posn, monad and gscan wrappers installed and exercised |
| Generated targets | Portable Haskell, portable debug, GHC packed-table and GHC debug modes; all four templates are retained |
| Custom interface | Authored AlexInput/alexGetChar/alexInputPrevChar and alexScanUser ABI used by GHC 6.2.2 |
| Source/parser dependencies | Actual base, array and containers providers; Happy regenerates the authored grammar |
| Build flags | No Cabal feature flags in this release; all Setup.lhs template/wrapper variants are built |
| Documentation | Original man page and complete authored XML/CSS/build sources installed |

The original GHC-target branches are retained. The generated portable target
selects MicroHs's actual imports explicitly, and the monad wrapper defers its
MicroHs superclass additions until the consuming compiler is selected. This
preserves older GHC consumers which do not have Applicative. The current native
MicroHs profile qualifies execution of portable scanners; it can emit the full
GHC target but does not establish native GHC ABI execution before #491 lands.

The exact GHC 6.2.2 archive is a separately hash-verified test source input:
https://downloads.haskell.org/~ghc/6.2.2/ghc-6.2.2-src.tar.bz2,
5,406,427 bytes, SHA256
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
The installed check extracts only its authored `Lexer.x`, regenerates it, and
also executes a compact custom-wrapper consumer. It never uses the archive's
generated `Lexer.hs` as an input. Compiling the complete GHC lexer and adapting
its freshly generated output remains part of the owning GHC recipe in #491.

The later Alex 3.2 source era has a different byte-oriented/UTF8 scanner ABI and
template layout. It is not substituted for this char-oriented first GHC rung.
This prerequisite covers the smallest complete generator which unlocks that
rung; subsequent native/compiler generations remain on #519/#491.

## Outstanding documentation and platform qualification

`doc/alex.xml` declares DocBook XML 4.2. Default HTML, single-file HTML and FO
rendering need the missing declared DocBook XSL stylesheets
[#514](https://github.com/trayanr/tvp/issues/514) and XML DTD/catalogs
[#515](https://github.com/trayanr/tvp/issues/515), alongside existing TVP
libxslt/libxml2 tools. Preserve the source and leave these outputs outstanding.
Upstream PDF/PS/DVI routes additionally name FOP or XMLTeX/pdfxmltex and dvips;
these need their actual source providers after the stylesheet prerequisite,
with the broader TeX work tracked in
[#516](https://github.com/trayanr/tvp/issues/516). The optional CHM/HxS recipes
explicitly require Microsoft's `hhc`/`Hxcomp`; those Windows-only tool routes
are not qualified by this x86_64 GNU/Linux profile. No documentation renderer
failure is suppressed, and no placeholder output is installed.

Other architecture qualification and native GHC consumers remain open work.
Three focused installed checks cover all wrappers, generator modes/fixed point,
and the GHC-shaped custom interface through ordinary automatic catalogue CI.
Full upstream suites and ad hoc compilation are not launched locally.
