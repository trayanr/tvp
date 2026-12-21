# Native Alex 2.3.2

This prerequisite advances Alex [#549](https://github.com/trayanr/tvp/issues/549)
and the GHC [#491](https://github.com/trayanr/tvp/issues/491) source ladder for
ShellCheck [#473](https://github.com/trayanr/tvp/issues/473). Broader Alex releases
remain outstanding on #549. Alex 2.1.0 keeps its existing construction procedure.

The official Hackage archive is 79,373 bytes with SHA256
`6715a4c27b15a74d8f31cbb6a7d654b9cb6766d74980c75b65dee7c627049f43`,
independently matched against all-cabal-hashes. GHC 6.12.3's four shipped lexers
identify this exact template era: 2.3.2 introduces strict FAST_INT_BINDING;
2.3.3 changes local names and 2.3.4 removes those strict bindings. The authored
scanner also changes its opening-brace rule to a right context, preserving the
first character of code actions instead of consuming it as 2.1 did.

The source-built registered GHC 6.10.4 compiles the complete generator. Existing
source-built Alex 2.1.0 regenerates authored Scan.x; Happy 1.18.4 regenerates
Parser.y. All archived generated modules are removed from compilation paths
first. A native generator regenerates its scanner, a second generator compiles
that result, and their scanner outputs must agree byte for byte. The archive's
own stale Happy 1.17 parser and older-template scanner are retained as provenance
data. They are never compilation inputs. Separately, an installed check compares
all four GHC 6.12.3 lexer outputs unconditionally, ignoring only blank lines and
source-position pragmas.

The complete Setup.lhs matrix is retained: four portable/GHC normal/debug
templates and ten wrappers (basic, posn, monad, gscan, lazy ByteString variants,
strict ByteString and both monadUserState variants). The upstream small_base
flag selects the real split array, containers and directory packages supplied
by GHC 6.10.4. No compiler ABI or generator-version macro is fabricated.
This is the original 8-bit scanner era; Unicode/UTF8 belongs to later Alex.
The 2.3.2 packed template emits strict patterns, so native GHC 6.10 compilation
explicitly selects `-XBangPatterns`; its `-fglasgow-exts` alone does not enable
that extension. The strict template is preserved unchanged.
The public template-directory option and alex_datadir override remain available.

The generator, templates, grammars, reconstruction sources, scanner evidence,
original man page and notices are installed before the artifact split. Runtime
data paths and ELF runtime paths are finalized afterward. Three focused checks
cover all wrappers, generator modes/fixed point and exact GHC 6.12.3 lexers.
Package compilation remains owned by automatic catalogue CI.

Authored documentation is installed. DocBook HTML needs the native XSL/DTD
providers tracked by #514/#515; PDF/PS/DVI additionally need the real FOP or
XMLTeX/dvips providers tracked by #516. Windows-only hhc/Hxcomp routes are outside
this x86_64 GNU/Linux profile. No renderer failure or output is substituted.
