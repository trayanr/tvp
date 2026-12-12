# C-built Hugs bootstrap interpreter

This is the deliberate `compiler-bootstrap` profile of Hugs 98 Plus Sep2006,
for the source-only Haskell ladder tracked by issues #491 and #473. It is built
with TVP's existing source-owned C toolchain and Bison. No GHC binary or Nixpkgs
Haskell dependency is introduced. Broader public Hugs interfaces remain tracked
on [#493](https://github.com/trayanr/tvp/issues/493).

The official 5,322,244-byte archive has SHA256
`aafaca9ca544572ebef70bbe86b5eb0abaa5d7c11c0b766d7db72a46b022bed5`.
Version `2006.09` names upstream's Sep2006 release. Two irrelevant precompiled
Windows/.NET example DLLs are removed before any construction step.

## Source chain and patch provenance

The candidate path is C → Hugs → MicroHs → GHC 6.2.2 → successive GHCs.
The implementation reference is
[ghc-bootstrap at cc45d7960ac167c257deebf15124c68beebd398e](https://github.com/andreabedini/ghc-bootstrap/tree/cc45d7960ac167c257deebf15124c68beebd398e).
Its two Hugs patches add pattern guards and interpreter capacity for MicroHs.
They retain the upstream BSD-style Hugs license; Andrea Bedini's attribution and
BSD3 terms are retained in `patches/LICENSE` and the installed `patches-BSD3`
notice, alongside Hugs's installed `License`. The patch files use zero context;
their application to the pinned archive produces the same source bytes as the
reference patches. Parser generation runs from patched `parser.y`
with declared TVP Bison, rather than consuming the shipped generated parser.

TVP's additional patch links the three C files declared by
`System.Posix.Internals`, which the bootstrap invocation previously omitted.
They supply its base-library helpers at `-O0`, preserving the upstream header
linkage and unoptimized GC-sensitive interpreter files. Source-library
preprocessing blanks a script's initial shebang and propagates C preprocessor
failures, including through pipes.

Bundled network 2.0 receives GNU socket feature visibility through its Cabal C
options, which reach both hsc2hs and FFI compilation. Its `getPeerCred` buffer is
repaired to allocate an entire `struct ucred`, rather than one `CInt`. The
installed module check verifies both peers' credentials and transfers a byte
through a Unix socket pair.

Bundled Cabal also passes its C definitions through hsc2hs's `--cflag`, alongside
the existing source-style `-D` arguments. The latter are emitted after the
template's system headers and cannot establish libc feature visibility alone.
The installed FFI check includes an hsc2hs GNU credential-type probe before
compiling and loading the C binding.

Installed hsc2hs defaults directly to the declared runtime C compiler, avoiding
both an ambient GCC search and the old base library's incorrect absolute-path
search. Explicit `--cc` overrides remain available. Its installed FFI check uses
a Coreutils-only PATH to exercise that ownership boundary.

The Unix dynamic-linker primitive module links the existing `cbits/HsUnix.c`
through a Hugs `CFILES` pragma, following the bundled process module. That C
source supplies the out-of-line RTLD helpers needed at `-O0`. The installed
module check verifies the GNU/Linux `Next` and `Default` handles and resolves
the process-ID symbol through `Default`.

The capacity patch reserves 40,000,000 interpreter cells and raises the evaluator
depth limit. These are the reference bootstrap settings, not measured minima.
They do not raise the process's C stack: the subsequent MicroHs construction
must explicitly provide its required stack limit (the reference uses
`ulimit -s unlimited`). Ordinary Haskell applications are not a reason to select
this specialized profile.

## Exact profile and remaining interfaces

| Interface | Construction scope / outstanding work |
| --- | --- |
| Haskell language | Haskell98 and extensions, including patched pattern guards; strict `+98` remains selectable. |
| Programs | `hugs`, `runhugs`, `ffihugs`, `cpphs-hugs`, `hsc2hs-hugs`. |
| Native integration | Shared-module FFI enabled; its installed compiler command uses the declared source-owned TVP C compiler. |
| Encoding / interaction | Fixed UTF8 is deliberate for bootstrap input. Upstream suppresses readline in this mode. A locale/readline public profile remains outstanding on #493. |
| Portable libraries | hugsbase, base, haskell98, Cabal, haskell-src, QuickCheck, mtl, fgl, HaXml, parsec, network, HUnit, unix, time, stm, xhtml. Every selected build must succeed; installed membership is checked. |
| Graphics/audio | X11/HGL, OpenGL/GLUT, OpenAL/ALUT are outside this compiler-construction profile. Complete public Hugs coverage requires their explicit compatible providers, tracked on #493. |
| Developer profiles | Profiling, debug, internal primitives, tag checks and stack dumps remain public-profile work on #493; ordinary upstream defaults are retained here. Timer and path canonicalization are enabled. |
| Platform | Native x86_64 GNU/Linux only. Windows GUI/nmake/Win32 and .NET examples are excluded. This does not establish a RISC-V Hugs port. |
| Documentation | Installed man page, notices, text and user-guide XML/CSS source. Rendered HTML needs a declared DocBook converter and remains outstanding on #493. |

The installed search default uses local inputs and the installed package tree,
with no ambient user or `/usr/local` package directories. Explicit Hugs flags
and environment overrides remain upstream interfaces.

All installation happens in the artifact stage. Finalization copies it, relocates
declared equal-width compiled/text prefixes, binds shell scripts, and repairs
owned ELF runtime paths. The original C sources need GNU89/common-symbol
compatibility with the current compiler; this does not disable all hardening or
silence all warnings.

Automatic CI owns compilation and three installed smoke checks: language/strict
mode and guard semantics, portable module integration, and actual C FFI
compilation/loading. The remaining ladder is not claimed to work in TVP until
each source-built rung and its installed interfaces pass normal CI.
