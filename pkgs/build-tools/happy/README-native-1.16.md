# Native Happy 1.16

This procedure ports Andrea Bedini's `ghc66/happy116.nix` from
`andreabedini/ghc-bootstrap`, revision
`5ae701d7bc208637aee225dfd11d606718cf218c`. The attribution and BSD license are
retained in `bootstrap/haskell`. TVP uses declared source-built providers and
does not import the reference Nix expressions or Nixpkgs.

The qualified installed GHC 6.2.2 compiles Happy from its authored sources.
Source-built Happy 1.19.5 regenerates both grammars first; the resulting native
Happy regenerates them for a second native generation. Installed checks compare
both generations byte for byte, regenerate them with the final executable, and
compare the main parser with upstream's shipped parser, ignoring only blank
lines and preprocessor line markers. The shipped parser is comparison data;
it is never compiled. Full upstream `Data.Version` and Cabal `Compat.ReadP`
sources from GHC 6.6 provide the compatibility interface missing in GHC 6.2.2.

All nine ordinary templates and four upstream GLR templates are installed.
The supported portable GLR debug template omitted by upstream's installer is
also generated from `GLR_Lib.lhs`. Ordinary, array, strict, monadic, multiple and
partial parsers, attributes, GLR decoding/filtering/labels, GHC/coercion targets,
parser debugging and developer diagnostics are enabled. A conditional `Show`
instance adapts Happy's existing old-`Set` branch for developer diagnostics.
The GLR debug template explicitly imports the `System.IO` functions used by
its original trace helper, covering both portable and GHC debug targets.
Happy 1.16 predates parameterized nonterminals.

Three focused installed checks exercise native consumers, parser regeneration,
all template families and both portable and GHC GLR debug output. They declare
the C locale and UTC explicitly. Compilation and checks run in automatic CI.
Generated documentation remains outstanding under #514 (DocBook XSL), #515
(DocBook XML 4.2) and #516 (dblatex/TeX); original XML, CSS and the manual page
are retained. The final wrapper binds installed templates, after the compiled
artifact boundary, and preserves the explicit `-t` override.
