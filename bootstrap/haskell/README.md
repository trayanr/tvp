# Haskell bootstrap attribution

Credit for the reference Haskell bootstrap design, build recipes and compatibility
work goes to **Andrea Bedini**, author of
[andreabedini/ghc-bootstrap](https://github.com/andreabedini/ghc-bootstrap).

The reference revision selected for TVP is
[`5ae701d7bc208637aee225dfd11d606718cf218c`](https://github.com/andreabedini/ghc-bootstrap/tree/5ae701d7bc208637aee225dfd11d606718cf218c).
Its [package graph](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/default.nix)
and [GHC 6.2.2 stages](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/default.nix)
describe the Hugs → MicroHs → GHC source bootstrap and subsequent compiler ladder.

Bedini's original scripts, Nix expressions, shims and documentation use the
BSD 3-Clause license, retained verbatim in [COPYING.ghc-bootstrap](COPYING.ghc-bootstrap).
Upstream-derived patches and files retain their respective projects' licenses;
see the reference project's
[license inventory](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/README.md#licence).
Adapted files must retain their applicable notices and identify the upstream
path, revision and TVP-specific changes.

TVP's current [GHC construction recipe](../../pkgs/compilers/ghc-bootstrap/README.md)
and [MicroHs recipe](../../pkgs/runtimes/microhs-bootstrap/README.md) remain with
their package families. Porting coverage and validation belong to each package's
recipe and CI evidence.

The GHC 6.2.2 entry builder consumes the pinned archive through TVP's source
factory, applies the complete pinned compiler patch series, and stages the
reference's compatibility modules and small C support directly. The patch
inventory and order remain recorded. No upstream Nix expression or Nixpkgs package set
is imported. The installed source inventory records the archive identity, patch
order and consumed file hashes. Later native bootstrap stages and compiler eras
have their own procedure and qualification boundaries.

The entry stage consumes the complete `hsboot`, `shims`, `common/shims`,
`shims-ghc` and `shims-h98` trees. Its deliberately limited construction
interfaces are kept separate from the complete native libraries built later.
The old separate time, locale and Directory SDKs and TVP compiler adaptation
layer are removed; the compiler's types and imports are not reconstructed by
a Python adapter. Target configuration and grammar regeneration still use
declared TVP tools. A narrow adaptation explicitly rejects unsupported host
RTS flags rather than silently ignoring them.
The reference IO facade also reexports the already implemented MicroHs EOF/seek/file-size
operations rather than defining duplicate names. Other compatibility sources
remain upstream-owned and are checked against the pinned archive plus these
explicit source adaptations.
The lexer user-code adaptation in `ghc622/tools/convert-lexer.py` is applied
as a source patch to GHC's authored `Lexer.x`, then regenerated with declared
Alex. The shipped generated lexer is not compiled.

The [runtime construction recipe](../../pkgs/runtimes/ghc-rts-bootstrap/README.md)
ports Bedini's `ghc622/nix/rts.nix` procedure and consumes his three RTS patches
from the same pinned revision. It uses TVP's complete GenApply provider and the
hosted compiler's measured headers, retaining the original source licenses and
the reference license alongside the installed provenance.

The [complete base library stage](../../pkgs/libraries/ghc-base-bootstrap/README.md)
ports Bedini's `ghc622/nix/base.nix` procedure. It consumes the pinned module-order
data and GMP regression fixture directly, while using TVP's existing hsc2hs,
GenPrimOpCode, hosted GHC and native RTS providers. Original GHC sources supply
the library modules and RTS linker roots; generated Haskell, interfaces and C
are rebuilt by the declared tools.

The [Haskell98 compatibility library](../../pkgs/libraries/ghc-haskell98-bootstrap/README.md)
ports the separate 30-module `haskell98` stage from Bedini's
`ghc622/nix/stage2.nix`. Its modules come from the official GHC source bundle
and use TVP's complete base and RTS providers. The native compiler stage that
consumes these libraries remains a separate procedure.

The [GHC 6.6 family](../../pkgs/compilers/ghc/README.md) ports Bedini's
`ghc66/ghc.nix` into a complete TVP era builder. It consumes both official
core and extralibs archives and builds the registered compiler used by the
next compiler era. TVP retains supported native code generation,
interpreter/Template Haskell, SMP, profiling/debug interfaces and compatible
bundled libraries rather than copying the reference's minimal profile.
Provider and package-metadata repairs remain explicit source patches; the
reference's generated-source comparison helper is consumed unchanged, with
the qualified Happy EOF repair recorded as an exact comparison-data delta.

The [GHC 6.10.4 procedure](../../pkgs/compilers/ghc/README-6.10.4.md)
separately adapts Bedini's `ghc610/default.nix` and
`common/regen-parsers.sh`. It uses the registered GHC 6.6, native Happy 1.18.4
and declared Alex providers, preserving authored-source comparisons and the
original staged Cabal/Make installation. Supported features and the independent
threaded/profiled compiler selections are recorded for that source era.

The [GHC 6.12.3 procedure](../../pkgs/compilers/ghc/README-6.12.3.md)
adapts Bedini's `ghc612/default.nix` into the first nonrecursive `ghc.mk`
builder. It retains supported shared libraries, eventlogs and both selectable
integer ABIs, restores the moved Haddock grammars, and uses the exact matching
native Happy/Alex source eras. Modern-tool repairs target the active build
rules rather than copying obsolete recursive Makefile patches.

The [native Happy 1.16 procedure](../../pkgs/build-tools/happy/README-native-1.16.md)
ports Bedini's `ghc66/happy116.nix`, consuming his template preprocessor,
generated-parser compatibility script and source comparison normalizer directly
from the pinned archive. TVP also builds the supported GLR templates, enables
developer diagnostics, and replaces the reference's small version shim with
complete original GHC/Cabal compatibility modules. Both native generations and
the upstream parser comparison remain installed checks.

The [native Happy 1.18.4 procedure](../../pkgs/build-tools/happy/build-1.18.4.nix)
extends that authored-grammar route with TVP's source-built GHC 6.6. This is the
generator named by GHC 6.10.4's shipped parsers. Happy's original sources and
template definitions supply the complete generator; archived generated parsers
are comparison data only. Native self-regeneration and the scoped upstream EOF
repair remain explicit, with the original Happy notices retained.

The [native GHC construction stage](../../pkgs/compilers/ghc-native-bootstrap/README.md)
ports the compiler portion of Bedini's `ghc622/nix/stage2.nix`. It uses original
GHC sources, freshly generated parsers and primitive tables, the reference's
comment-only source fix and explicit source order, and TVP's qualified target
libraries. No MicroHs-specific compiler implementation is copied into this stage.
