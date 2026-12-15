# Native Happy 1.19.4

This independent source-era procedure builds the complete native generator
with source-built GHC 7.4.2, qualified by CI495. GHC 7.8.4 names Happy 1.19.4
in all five shipped parser headers and requires Happy >=1.19. The existing
MicroHs-built Happy 1.19.5 remains the earlier bootstrap provider; it is not
replaced by or made dependent on this native compiler route.

The official Hackage archive is 160,497 bytes with SHA256
`6be499f66c61f8c48cbbbcb70515eb8e62c2bfa08adcc8c9474e7ae343a6936d`.
Independent all-cabal-hashes metadata records the same size and digest.
The archive owns `Setup.lhs`, the original Cabal description, both authored
grammars, templates, examples and BSD3 license. Its two generated parser
seeds identify Happy 1.19.0; they are retained as uncompiled provenance data.
Neither archived parser is an input to a native compiler invocation.

Happy 1.19.5 regenerates both authored grammars before the first native
compile. That native executable regenerates both parsers, and a second
native executable is built from those new products. Exact byte comparison
verifies both native generations' fixed point. Installed regeneration must
produce those same outputs. GHC 7.4 predates parallel module compilation;
these dependent generations use its supported `--make` interface without a
fixed Make worker budget.

Native compilation explicitly hides unrelated packages and exposes the
upstream `small_base` dependencies: base, array, containers and mtl. GHC7.4's
separate haskell98 compatibility package also exports Prelude and must not be
exposed alongside base. This changes package visibility, not the supported
Haskell language or generated parser backends. Installed consumers use the
same selection, adding the real ghc-prim package for optimized GLR primitives
and pretty for forest rendering.

| Upstream feature or build choice | Installed behavior |
|---|---|
| `small_base` Cabal flag | Uses the compiler's actual base 4.5, array, containers and mtl packages. The obsolete monolithic base `<2.1` ABI cannot coexist with GHC 7.4's installed interface. |
| Ordinary, array, strict, monadic, multiple and partial parsers | Enabled and checked with real successful and failing consumers |
| Parameterized rules and attribute grammars | Enabled; inherited conditions retain rejection assertions |
| Portable, optimized GHC and coercion backends | Enabled |
| Ordinary and GLR debug runtimes | Enabled; traces and ambiguity/forest behavior checked |
| GLR trees, semantic filtering and labels | Enabled |
| Developer grammar/LR/action/goto/lookahead diagnostics | Enabled through the native `DEBUG` build |
| Runtime templates | All thirteen files declared by `Setup.lhs`, plus the supported portable `GLR_Lib-debug` omitted by Setup |
| GHC 7.8.4 authored-parser compatibility | All five exact-source parser products must agree after blank/location-line normalization only |
| Manual and documentation sources | Relocated man page, XML/CSS, original source, examples and tests installed |
| Rendered HTML/PDF/DVI/PS documentation | Outstanding DocBook DTD/XSL and document-tool prerequisites #514/#515/#516 on Happy #501 |

This source already contains the upstream EOF repair and ordinary debug
bindings, so neither the earlier EOF backport nor its comparison-data patch
is applied. The remaining debug compatibility patch supplies the actual
LR-item `Show` instances, removes unused obsolete `System`/`System.IOExts` imports,
and binds GLR debug to the real `System.IO` and `Text.PrettyPrint` interfaces.
It does not alter ordinary parser tables or templates.

The release's generated `HappyIdentity` Applicative method calls itself
recursively. Backport upstream commit
[`ff565fa7f2730b76a9ab00429501d91a7780862d`](https://github.com/haskell/happy/commit/ff565fa7f2730b76a9ab00429501d91a7780862d)
verbatim: emit `(<*>) = ap` and its `Control.Monad (ap)` import. GHC 7.8.4's
five archived products already contain this correction despite retaining
the 1.19.4 version header. A bounded non-monadic consumer forces generated
Applicative application in portable and optimized array/coercion modes;
the existing strict source comparisons retain every executable line.

The focused ordinary check extracts the five pristine GHC 7.8.4 parser
products and their authored `.source` grammars from the official archive
(SHA256 `c319cd94adb284177ed0e6d21546ed0b900ad84b86b87c06a99eac35152982c4`).
Only the authored grammar is passed to the generator. The main grammar's
three source-location CPP macros use the declared compiler driver, without
fabricating target headers. Every product must match with GHC's actual
`-agc --strict` generator flags. No version mismatch is waived and no
comparison-data patch is applied. A failing comparison remains visible in
ordinary automatic CI.

Template preprocessing follows this archive's complete `Setup.lhs` matrix.
Modern CPP marker normalization follows Andrea Bedini's
`ghc66/cpp-template.sh` at revision
`5ae701d7bc208637aee225dfd11d606718cf218c`; attribution and the reference BSD
license remain in `bootstrap/haskell`. The small `Paths_happy` metadata
module supplies the actual package version and runtime data-directory
environment interface. No compiler version is fabricated and no Haskell
boot or library interface is reconstructed. Production compilation and data
installation precede the artifact split; finalization binds the data path,
relocates the manual and audits runtime prefixes through declared providers.

Installed generator, compilation and execution checks use bounded timeouts.
Windows CHM/HxS tooling is outside this native GNU/Linux profile. No feature
is excluded because of build cost, worker capacity or recipe size. Source
inspection and evaluation do not qualify these new outputs; compilation,
the three focused installed suites and signed publication require automatic CI.
