# Authored scanner for the first Alex construction generation

The independently authored scanner comes from Andrea Bedini's
`ghc-bootstrap`, pinned to commit
`5ae701d7bc208637aee225dfd11d606718cf218c`, at
`ghc66/alex210ddc/Scan.hs`:
https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc66/alex210ddc/Scan.hs

The recipe fetches the declared reference archive through TVP's source factory,
SHA256 `1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa`,
and extracts the scanner and original license without evaluating upstream Nix.
No repository copy of the implementation is maintained. The consumed scanner's
exact bytes remain unchanged: 11,704 bytes, SHA256
`6dc0424a780dd348166f83f67975ceb866fb8ba8a67766d4376eaf104b9a8424`.
The reference's BSD 3-clause license and copyright are extracted and installed
as `LICENSE.authored-scanner`; the copied Alex actions retain Alex's upstream
license through the source archive and installed notices. Installed provenance
records the author, revision, archive/source hashes and source path.

This file is a source implementation of the bootstrap scanner, rather than a
release-generated lexer or encoded table input. It spells out the 23 rules of
Alex 2.1.0's authored `src/Scan.x` using character predicates and regular
expression combinators. Its matcher keeps the longest match and the first rule
on ties, updates positions through the original `ParseMonad.alexGetChar`, and
implements the original start-code transitions. The complete Token/action/lexer
Haskell tail independently matches the official `Scan.x` tail exactly, except
for the documented `not.isSpace` to `not . isSpace` composition spacing.

The bootstrap implementation contains no generated DFA arrays or copied Alex
engine template. It is only for the first generator construction; the installed
full generator must use a scanner regenerated from the authored upstream
`Scan.x`, with the parser regenerated from upstream `Parser.y` by the declared
source-built Happy. Archived `src/Scan.hs` and `src/Parser.hs` must not enter that
construction. Ordinary automatic CI must qualify generation stability and the
installed scanner interfaces; source inspection alone does not establish those
runtime results.

The owning compatibility patch uses actual TVP Data.Map and array providers,
ports the original monads to real modern superclass interfaces, preserves the
historical GHC output branches, and selects modern imports explicitly for
MicroHs portable consumers. No GHC version macro or reduced provider shim is
introduced. Monad-wrapper superclass instances are guarded in the emitted
scanner, so they are retained for MicroHs without breaking historical GHC
consumers which do not have Applicative.
