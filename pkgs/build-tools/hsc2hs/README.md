# Historical hsc2hs source provider

This provides hsc2hs 0.65, the complete authored tool bundled with GHC 6.2.2,
for [#522](https://github.com/trayanr/tvp/issues/522), the GHC source ladder
[#491](https://github.com/trayanr/tvp/issues/491), and the original ShellCheck
source/development migration [#473](https://github.com/trayanr/tvp/issues/473).
It needs the existing source-built MicroHs and cpphs providers, without a new
binary seed or a native GHC compiler.

The literal version in `ghc/utils/hsc2hs/Main.hs` is 0.65. This release has no
standalone Hackage archive; its source is the official GHC archive:
https://downloads.haskell.org/~ghc/6.2.2/ghc-6.2.2-src.tar.bz2,
5,406,427 bytes, SHA256
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
Inventory all four original tool files and preserve the GHC BSD3 license and
authored user-guide documentation. Generate only honest selected-platform
Config metadata; no archived generated compiler source enters construction.

## Interfaces and providers

| Upstream 0.65 interface | Qualification |
| --- | --- |
| CLI | All output/template/CC/LD/Cflag/include-path/LDflag/include/define/no-compile/verbose/help/version options and multiple input files |
| C ABI | const, const_str, type, size, offset, peek, poke, ptr, enum and Haskellized names |
| C/Haskell generation | Full #def header/C sidecars, custom #let macros, includes/defines/undefs/conditional directives and original source LINE/error handling |
| Build flags | No Cabal feature flags or external Haskell library graph in this source era |
| C interfaces | Actual declared MicroHs HsFFI.h, compiler/linker from the selected TVP base, and that compiler's Binutils/libc closure |
| Parser | Original deterministic parser semantics with real modern Functor/Applicative/MonadFail/Alternative/MonadPlus interfaces |
| Native tools | MicroHs source compiler, declared cpphs preprocessing, actual Bash/Coreutils launcher and configured C compiler/linker roles |
| Documentation | Complete authored hsc2hs sources, original Makefile/script/template and GHC utility-guide sources/notices |

The public launcher resolves its installed root and delegates arguments unchanged
to the native program. Compiler/header/template defaults are selected after
GetOpt has parsed options, preserving explicit overrides, option arguments and
short-option clusters. The default compiler is the selected TVP GCC driver,
with the actual MicroHs HsFFI include root; the linker follows that compiler
unless explicitly selected. An explicit compiler is responsible for its own
header profile, preserving the upstream override boundary. A template selected
by the caller is retained. The default template follows the actual native
executable across the artifact/finalization boundary.

Owning source ports use actual System.Environment/Exit/Process/Directory/IO and
modern class interfaces instead of Haskell98 module shims or a fabricated GHC
version. The unwrapped compiler fallback is declared Config metadata, rather
than an ambient ghc command. The source-built native program, template, modules,
launcher and notices are installed before the artifact split; finalization
copies artifacts and repairs native output paths.

## Required process-status repair

The pinned MicroHs System.Process and System.Cmd implementations return raw
POSIX libc `system` wait status as ExitFailure. The original hsc2hs correctly
forwards a failed compiler/linker/generated-program status through exitWith;
forwarding an encoded status such as 1792 to C exit can truncate to success.
Repair the owning provider and keep every consumer failure assertion.

The repair uses actual POSIX wait macros through registered runtime interfaces
so native and serialized runners agree, checks libc failure through errno,
preserves the native Windows contract, and shares the System.Cmd implementation.
The existing MicroHs native leaf checks direct process statuses, serialization
and failed-status forwarding in addition to its prior FFI/errno/ByteString
assertions. The hsc2hs failure leaf independently exercises failed compiler,
linker and generated programs. No command failure is suppressed.

## Pending scope

Three focused installed checks qualify the ABI/template interface, generated
C/header/CPP/custom-macro/tool-role behavior, and CLI/error/no-compile/multiple
input/failure behavior through ordinary automatic catalogue CI. Source inspection,
evaluation and shell syntax checks alone do not claim runtime success. No ad hoc
compiler/generator build or extra catalogue/upstream run is launched locally.

This first native construction profile defaults to MicroHs's actual HsFFI header.
A future GHC-header profile needs the qualified GHC provider and its real target
configuration. Other architectures remain unqualified. The original hsc2hs
manual is part of GHC's DocBook SGML 3.1 user guide; rendered output needs its
actual SGML/DSSSL/Jade and optional print toolchain on #491. The Happy/Alex XML4.2
DTD/XSL issues do not satisfy that schema. Keep those scopes open on #522/#491.
After validation, the GHC recipe must use this declared tool alongside actual
Alex and Parsec, then continue its complete compiler/library/runtime chain.

## GNU inline emission compatibility

Catalogue357 confirms that the original inline #def emitter places an extern
inline body in the generated header and a separate ordinary definition in its
C sidecar. GNU89 permits that pattern; modern GCC's standard-inline semantics
report a redefinition. Keep the inline interface and repair its owning emitter.
For GNU C standard-inline modes, mark that existing extern-inline definition
with the GNU inline attribute; preserve the GNU89 and non-GNU branches. Do not
force consumers onto an older compiler merely to conceal the source boundary.
The generation smoke check retains its ordinary/inline native assertions and
links the real generated header/sidecar under GNU89 and GNU11 as well.

The same run passes hsc2hs's exact compiler/linker/generated-program failure
checks and the MicroHs native/serialized status checks. Its separate ABI check
finds missing MicroHs runtime registrations for existing char/short Storable
implementations. Repair the owning registrations and retain the actual struct
ABI consumer; changing the consumer's unsigned-short field would hide the
missing interface.

## UTF-8 emission from the MicroHs profile

The original byte-oriented C-string emitter uses a Haskell character's numeric
value as an octal C byte. The MicroHs profile reads UTF-8 as Unicode characters,
so this corrupts non-ASCII text: old-time 1.1.1.0 contains a valid UTF-8 `±`
comment, but the original generator emits the lone byte `0xb1`. The downstream
cpphs UTF-8 reader then rejects that generated source. Higher characters can
also exceed the old emitter's octal-digit calculation.

Encode each Unicode character as UTF-8 bytes before applying the existing C
byte escapes in this profile. Preserve quotes, apostrophes, question marks,
backslashes, control characters and line handling, and leave historical
compiler branches unchanged. The generation leaf verifies exact authored UTF-8
comment/string bytes in actual generated output, then compiles that output
through declared cpphs and MicroHs and checks independent numeric codepoints.
It covers one-, two-, three- and four-byte characters, following digits and
Haskell escapes while retaining every native C/header and process assertion.
