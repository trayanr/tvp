# Polyparse modules for the source compiler ladder

This is the deliberate `microhs-source-modules` profile of Polyparse1.12,
the parser prerequisite of cpphs1.20.9 on the path to source-built GHC (#491)
and the ShellCheck migration (#473). Public GHC/Cabal registration remains
tracked on [#497](https://github.com/trayanr/tvp/issues/497).

Official Hackage source: `polyparse-1.12.tar.gz`, 32,625 bytes, SHA256
`f54c63584ace968381de4a06bd7328b6adc3e1a74fd336e18449e0dd7650be15`.
Independent downloads agree. The archive contains only source/package/license
inputs, with no executable, C component or generated compiler payload.

## Interface and compatibility scope

Install all18 shipped source modules under `lib/polyparse-bootstrap/src`:
13 core APIs and all5 ByteString/Text APIs which upstream's Cabal file gates
on GHC. The selected MicroHs supplies their base/ByteString/Text interfaces.
Plain/token, state, lazy/state-lazy, callback lexer, HuttonMeijer variants,
Text.Parse, ByteString/Char8/Text/StateText and Text.Parse.ByteString remain
available; there are no upstream user flags or executables to omit.

The source-only profile is consumed with an explicit module search path. It
does not install GHC `.hi`/archive files, a Cabal database entry or claim an
arbitrary compiler ABI. Those interfaces require the source GHC provider in
#491 and remain on #497. This profile is needed to construct cpphs before a
GHC exists. Its validation compiler is an explicit test-only dependency;
installed consumers declare their own compiler/base dependencies.

The zero-context source patch reproduces the Haskell postimage of the reviewed
[cpphs source-bootstrap reference](https://github.com/andreabedini/ghc-bootstrap/tree/cc45d7960ac167c257deebf15124c68beebd398e/cpphs),
which records the edits in malcolm-wallace-universe commit
`3ec065411afb499f4c73d74be0e70e2454d0ed29`. It supplies modern MonadFail
instances and compatible source layout. The exact patch retains whitespace in
removed upstream lines; its added code and other changed files are clean.

A second source patch makes the ByteString Maybe parser's error-formatter
composition explicit: `++) . indent 2` instead of `++).indent 2`. MicroHs0.17
always enables record-dot syntax, so the adjacent `.indent` enters the record
selection parser. Its fallback to composition occurs after fixity resolution
and groups the application incorrectly. Spacing the operator matches the
existing plain Text.Parse implementation and retains the original error
prefix/indentation.
Catalogue320 exposed this source-era syntax boundary after all three repaired
MicroHs checks passed. The streams consumer checks Just/Nothing values, the
exact invalid-constructor diagnostic and its remaining input.

Before preprocessing, adapt the MicroHs branch of the specialized ByteString
integer parser. Upstream MicroHs0.17 does not implement Char8.readInteger;
Polyparse already supplies a generic decimal parser. Retain the original first
digit guard and failure text, and map that existing parser's success value and
remaining input into the same result. GHC's optimized source branch remains
unchanged. This addresses a verified upstream API gap, not an omitted TVP
artifact or a reason to remove Text.Parse.ByteString.

Preprocess only directive-bearing modules, using the owned C preprocessor with
traditional mode, `__MHS__=1` and the reference's compatible base-feature
predicate (4.19.1 semantics). This is an API-selection predicate, not a GHC
package/ABI version. Defining MicroHs is essential for Lazy/StateLazy to omit
obsolete Monad.fail methods. Reject trailing backslash lines before traditional
preprocessing rather than allowing C line joining to corrupt Haskell source.

All preparation and complete module installation happen before the artifact
split; finalization copies the source artifact. No compiler execution or
upstream suite is performed outside automatic CI. Three installed native
consumer checks import all18 modules and exercise parsing/commit/MonadFail,
state/lazy/legacy/lexer APIs, Unicode/ByteString streams and deserialization.
Large signed integers, leading zeroes, remainders and rejection behavior qualify
the ByteString adaptation. Source review/import coverage is not a substitute
for those automatic installed results.

Catalogue319 found that upstream MicroHs0.17 accidentally re-exports list
`span`/`break` from `Data.Text.Lazy`, instead of providing their Text interfaces.
Polyparse's Text/StateText API stays intact. The same prerequisite PR repairs
those two functions in the MicroHs provider and qualifies lazy chunk/Unicode
behavior there. The streams consumer retains its original assertions and also
checks no-match success, exact failure with unchanged state/remainder, and
Unicode reparsing. This provider change affects the declared validation compiler
and its consumers; it does not alter Polyparse's production source artifact.

## Notices

Keep the complete modified module source, COPYRIGHT, LICENCE-LGPL and
LICENCE-commercial. This modified source profile selects LGPL2.1; it does not
claim the source's exception/commercial alternative for unmodified binaries.
Preserve the pinned reference project's BSD3 attribution separately; it does
not replace the upstream library's notices.
