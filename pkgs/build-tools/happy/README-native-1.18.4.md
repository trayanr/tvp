# Native Happy 1.18.4

This procedure builds the authored parser generator with TVP's source-built
GHC 6.6. It matches the Happy version named by GHC 6.10.4's shipped generated
parsers. The archive's two generated compiler parsers under `dist/build` remain
comparison data only. Source-built Happy 1.19.5 regenerates both authored
grammars; the native generator then regenerates them before its installed build.
The two native generated outputs are compared by the installed check.

The original `Setup.lhs` defines thirteen templates. All are supplied, together
with the portable `GLR_Lib-debug` template selected by the supported CLI but
omitted by Setup. Function/array/strict/monadic/multiple/partial parsers,
parameterized rules, attributes, GLR tree/filter/label generation, portable/GHC
debug modes and developer diagnostics remain enabled. The native GHC 6.6 base
provides its original Array/Map/Set interfaces; this selects Happy's non-split
base dependency profile. No replacement Haskell library SDK is introduced.

Narrow source patches restore developer-diagnostic Show instances, real GLR
debug/primitive imports, ordinary debug helper bindings, and the upstream EOF
repair fixed in Happy 1.18.7. The expected EOF difference is applied only to
copies of shipped comparison files. Grammar tables and remaining generated text
stay compared.

The manual and source XML/CSS are installed. Rendered HTML requires the DocBook
XSL/DTD/catalog work tracked in #514/#515; PDF/DVI/PS additionally needs #516.
These interfaces remain outstanding on Happy #501. Windows CHM/HxS tooling is
outside this native Linux profile.

The template preprocessing follows Happy's own `Setup.lhs`. Modern CPP marker
normalization follows Andrea Bedini's `ghc66/cpp-template.sh`, revision
`5ae701d7bc208637aee225dfd11d606718cf218c`. Attribution and the reference BSD
license are retained in `bootstrap/haskell`; this procedure imports no reference
Nix expression or Nixpkgs package set.
