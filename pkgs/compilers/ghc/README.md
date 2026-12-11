# GHC 6.6 source-era installation

This complete era procedure ports Andrea Bedini's `ghc66/ghc.nix` from
`andreabedini/ghc-bootstrap`, pinned at
`5ae701d7bc208637aee225dfd11d606718cf218c`. Attribution and the reference BSD
license remain in `bootstrap/haskell` and the installed output. TVP supplies
its own declared compilers, native libraries and tools; no Nixpkgs expression
or Haskell closure is imported.

The original GHC 6.2.2 installation is the stage1 construction compiler.
GHC 6.6's original Make procedure then builds its own target libraries and
stage2 compiler. The boot compiler's unregisterised ABI does not require the
stage2 target to remain unregisterised: the original config.mk documents
that distinction explicitly.

Both official source archives are inputs:

| Archive | SHA256 |
|---|---|
| `ghc-6.6-src.tar.bz2` | `79b2a29136d56c8120a526188297603304dc80d3093cda76fde939df7d4dcc7e` |
| `ghc-6.6-src-extralibs.tar.bz2` | `1c811695d074c7560ca9bd7773523f817ccb57390044392a1ad92cf0079bea29` |

The normal family source also declares stable official release discovery.
Core and extra libraries retain their original source ownership and licenses.
The selected package list includes real X11/HGL bindings and arrows0.2;
arrows's retained Makefile and installed package metadata are corrected to
match the actual bundled source version. Original release notes and preferred
metadata also establish base2.1, stm2.1, fgl5.3 and X11 1.2; stale Make/configure
identities are repaired narrowly. Bundled Unix remains1.0, as documented by
the release, despite its conflicting standalone Cabal metadata.

## Profiles and coverage

| Feature | Registered default | Unregisterised profile |
|---|---|---|
| Optimizer and via-C backend | Enabled | Enabled |
| x86_64 native code generator | Enabled | Incompatible with this ABI |
| GHCi and Template Haskell | Enabled in stage2 | Enabled in stage2 |
| Threaded RTS | Enabled | Enabled |
| True SMP and split objects | Enabled | Upstream ABI restriction |
| Vanilla, profiling and ticky libraries | Enabled | Enabled |
| Compatible debug RTS modes | Enabled | Enabled |
| Core and compatible extra libraries | Enabled | Enabled |
| X11/HGL native dependencies | Declared | Declared |

The source supports this x86_64 native/interpreter/SMP configuration in
`mk/config.mk.in:229–278`. The reference's minimal source-only ladder settings
are not inherited as unsupported-feature claims. The optional profile is
available through `variants.unregisterised.ghc_6_6`.

Source and provider adaptations remain narrow:

- Authored and release configure probes accept modern Perl5, test an ANSI C
  linker input and discover the declared ncursesw interface for Readline.
- Original RTS metadata carries the GNU89, wrapping and non-PIE C ABI flags
  needed by this source era and the declared compiler.
- Glibc owns its compatible execvpe implementation. Only the conflicting
  bundled declaration/function are guarded; the original timer-reset helper
  remains intact.
- The original process implementation binds its shell to declared Bash before
  compilation, preserving GHC6.6's actual process/argv0 semantics.
- Native Happy1.16 and source-built Alex2.1 regenerate authored parsers and
  lexers. No shipped generated parser, lexer, native object or interface is
  used as a compiler seed. Original HSC, primitive and runtime generators run
  through the declared native toolchain.

Installed source comparisons retain pristine shipped files. A separate
comparison copy receives only the explicitly enumerated Happy EOF repair,
whose producer/template changes were qualified with Happy1.16. Lexer outputs
receive no such delta. The reference normalizer ignores only blank lines and
preprocessor line markers; parser tables and semantic actions remain compared.
Neither comparison tree is compiled. Source and applied-input inventories
remain with the installed provenance.

Compilation and original installation precede the artifact split. Finalization
relocates text drivers/database, binds declared runtime commands and repairs
RPATHs before output audits. Installed checks use the final output and exercise
native compiler/library APIs, supported runtime ways, interpreter/Template
Haskell, HSC generation and source regeneration evidence. Locale and timezone
are explicit; graphics checks do not require a display server.

## Outstanding supported integrations

These are unfinished work, not waived features:

| Integration | Tracking |
|---|---|
| Native OpenGL / GLU, then GLUT | #574 / #575 / #576 |
| Native OpenAL, then ALUT | #577 / #578 |
| ObjectIO Linux GTK interface and ABI qualification | #579 and #491 |
| Source-built compatible Haddock | #580 |
| DocBook XML4.2, XSL and PDF/PS tools | #515 / #514 / #516 |
| Dynamic Haskell libraries: source PIC/runtime-closure port | #491 |
| Profiled compiler and threaded/profiling driver combination | #491 |

For this release, `StaticFlags.hs:433–465` rejects threaded/profiling combinations
before filtering RTS-only ways despite the corresponding RTS archive rules.
The compiler executable's profiled way also meets its unconditional threaded
flag. Qualifying that driver/procedure combination remains separate work;
compatible profiling and threaded modes stay enabled.

GranSim and PVM modes require a verified source port: `Schedule.c` passes a
collector callback to `markSparkQueue(void)`, whose implementation still refers
to the obsolete MarkRoot interface; PVM additionally lacks a declared native
provider. The driver also names an absent concurrent package. Exact evidence
and prerequisites remain on #491. Nested parallel arrays are explicitly broken
in upstream6.6 release notes (`6.6-notes.xml:362`). Win32 APIs and legacy
ILX/.NET/Java backends require their own platform/source qualification outside
this native GNU/Linux build. These scopes do not restrict compatible later eras.

For dynamic libraries, the original user guide explicitly disclaims Unix
Haskell shared-library support (`packages.xml:1009`) and marks x86 Linux
PIC/dynamic support unfinished (`phases.xml:608–627`). More specifically,
`nativeGen/PositionIndependentCode.hs` has no x86_64 `initializePicBase`
implementation: its non-Darwin/non-PowerPC/non-i386 branch panics. The RTS
forces static mode and lacks a qualified shared-runtime closure. These are
source-era constraints requiring an actual PIC/runtime port; a default-off
setting alone is not the reason for the exclusion.
