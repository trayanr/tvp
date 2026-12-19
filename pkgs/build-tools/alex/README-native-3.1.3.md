# Native Alex 3.1.3

This independent source-era procedure supplies the scanner-template format
in the three generated lexers shipped with GHC 7.8.4. It advances
[Alex #549](https://github.com/trayanr/tvp/issues/549),
[GHC #491](https://github.com/trayanr/tvp/issues/491) and the
[ShellCheck #473](https://github.com/trayanr/tvp/issues/473) source ladder.
The broader Alex release inventory remains outstanding on #549.

The [official Hackage archive](https://hackage.haskell.org/package/alex-3.1.3/alex-3.1.3.tar.gz)
is 99,868 bytes, SHA256
`8d41a6e72a016155f00c846f7146ab4b27fe9640668a4b592d6a9b856f970a92`,
matching the independently retained
[all-cabal-hashes record](https://raw.githubusercontent.com/commercialhaskell/all-cabal-hashes/hackage/alex/3.1.3/alex.json).
The official
GHC 7.8.4 XZ archive is pinned for the installed source comparison, SHA256
`c319cd94adb284177ed0e6d21546ed0b900ad84b86b87c06a99eac35152982c4`.

Source inspection distinguishes this era from Alex 2.3.5: 3.x supplies the
UTF-8 byte-scanning interface required by GHC 7.8 and the GHC >7.6 primitive
comparison wrappers. Alex 3.1.3 adds the two Clang CPP barrier comments present
in all three GHC 7.8.4 scanner kernels; 3.1.0 through 3.1.2 lack them.
The 3.1.3 and 3.1.4 generator output/kernel procedures agree, so 3.1.3 is the
earliest verified matching era. Preprocessing its GHC template reproduces
the complete embedded kernels in parser/Lexer and cmm/CmmLex; its predicate-free
GHC template reproduces genprimopcode/Lexer. Only blank and source-location
lines are normalized. The substantially newer 3.2.7.4 reference recipe is not
used to waive this source agreement.

The construction compiler is registered ordinary GHC 7.4.2, qualified across
all twelve profiles in CI495. Its original Cabal 1.14 Setup interface compiles
this release's unmodified Setup.lhs. The `small_base` flag selects the actual
split base/array/containers/directory interfaces. QuickCheck >=2 is a real
executable dependency: Data.Ranged imports its property and Arbitrary/CoArbitrary
interfaces. The declared native QuickCheck 2.6 package database preserves these
interfaces and matches GHC 7.4.2's package ABI.

Before compilation, the builder moves the two authored grammars outside src,
removes all archived generated modules and dist products from compilation, and
regenerates Parser.y with source-built Happy 1.19.5 and Scan.x with qualified
native Alex 2.3.5. The latter grammar uses the existing start-code/right-context
syntax and its custom ParseMonad supplies both character and byte input APIs.
Two fresh native generations then require a byte-identical scanner fixed point.
The old source scanner and the release's newer dist scanner remain comparison
data. The installed generator check compares the latter against fresh output,
ignoring only blank/source-location lines.

The original Setup build and copy hooks generate and install all five target
templates and ten wrappers, including the predicate-free GHC template, both
debug modes, lazy/strict ByteString, positional, monadic, user-state and gscan
interfaces. Unicode/UTF-8 is the default; `--latin1` remains selectable.
Output/info/template/version/help/debug/GHC options and `alex_datadir` are
preserved. No generated Paths module or custom template preprocessor is authored
by TVP. Cabal configures a neutral root prefix; finalization supplies the actual
data directory through the standard Cabal environment override and repairs ELF
runtime paths after the compiled artifact split.

Three focused installed checks exercise every wrapper, non-ASCII and non-BMP
Unicode in text and ByteString inputs, Latin-1, longest match/rule priority,
positions, monadic state, start codes, right contexts, portable/GHC debug behavior,
custom template/data-directory overrides, malformed input, the scanner fixed
point, and custom byte input/user predicates. All three GHC 7.8.4 authored
lexers must regenerate with complete non-location source agreement. Actual
compiler-module execution remains on GHC #491; no source comparison is claimed
as a GHC build or runtime pass.

Source inspection and evaluation do not establish an installed result. Normal
automatic CI must build the native output and run these checks. Documentation,
examples, tests, notices and man page remain installed; rendered DocBook formats
still need the providers tracked on #514/#515/#516. Existing Alex 2.1.0, 2.3.2
and 2.3.5 constructions and their original installed assertions remain unchanged.
