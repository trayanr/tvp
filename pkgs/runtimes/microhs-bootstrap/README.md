# Source-built MicroHs compiler-construction profile

This is the deliberate portable `compiler-bootstrap` profile of MicroHs
0.17.0.0, needed by the source Haskell ladder in #491 and primary ShellCheck
issue #473. Full public MicroHs profiles and distribution tools remain tracked
on [#495](https://github.com/trayanr/tvp/issues/495).

The official v0.17.0.0 tag identifies commit
`3346ca96fad1c701c55dd263b01975969a676278`. Its 3,856,104-byte archive has
SHA256 `69332175c632fb98f99f1fd757fc2421a656c4f30fdfc2e82986bb4d8de659e9`;
independent downloads agree. Makefile, Cabal and Haskell version metadata agree.

## Construction and qualification

The initial floor remains TVP's existing source-owned C chain. The first
Haskell provider is the validated `hugs-bootstrap_2006_09`, landed in PR494 and
validated on master by catalogue315. This family adds no downloaded Haskell
compiler or Nixpkgs Haskell closure.

Before construction, remove the entire shipped `generated/` tree (including
compiler C, serialized base package and JavaScript) and the precompiled
`web-mhs/mhs-embed.js`/`.wasm`. No shipped compiler artifact is compiled or run.
Regenerate `src/runtime/MachDeps.h` from its source with the owned C compiler.

1. Hugs interprets MicroHs's Haskell sources and emits fresh `hmhs.c`.
2. The owned C compiler builds that first native compiler. It recompiles the
   same Haskell sources into fresh `mhs.c`, which becomes the installed compiler.
3. An automatic installed check recompiles those same sources and compares the
   resulting C byte-for-byte with generation 2.

This follows the reviewed source route in
[ghc-bootstrap at cc45d7960ac167c257deebf15124c68beebd398e](https://github.com/andreabedini/ghc-bootstrap/tree/cc45d7960ac167c257deebf15124c68beebd398e/mhs).
MicroHs 0.17.0.0 already supplies its Hugs compatibility modules; do not apply
the reference's older 0.16.8 shim patch. The Hugs generation deliberately omits
`-z`: compression is explicitly unavailable in the Hugs compatibility layer.
The process stack limit is raised for that interpreted construction step.

Both native generations use the same relative module search paths and clear
package lookup. Source locations are embedded in generated error strings, so
the installed fixed-point check retains these relative names. Our declared
preprocessor defaults differ from upstream's ambient command names; this is a
source fixed-point qualification, not a claim of byte identity with the
release's shipped compiler C. No broad upstream regression suite is launched.

Upstream documents arithmetic-overflow compatibility concerns for historical
Hugs. The selected Hugs profile and source route are qualified by ordinary CI;
any confirmed provider defect belongs in that provider, preserving assertions.

## Features and remaining public work

| Interface | This construction profile / outstanding work |
| --- | --- |
| Compiler/runtime | Native `mhs`, combinator evaluator `mhseval`, source libraries and runtime/compiler sources. Upstream language extensions remain enabled. |
| Integer | Upstream portable bundled imath. A separately selectable GMP implementation needs explicit GMP wiring and qualification on #495. The two backends cannot coexist in one runtime. |
| Native Unix | Upstream defaults retain concurrency/STM, sockets/nonblocking IO, UTF8, math, files/directories/time, serialization/compression and profiling ticks. Bundled native line editing adds no readline/haskeline dependency. |
| Native compilation | Installed Unix/LTO/x86/debug configurations name the declared source-owned C compiler. The upstream explicit environment-driven target remains selectable. |
| CPP and `.hsc` | Defaults name the declared Hugs `cpphs-hugs` and `hsc2hs-hugs`. Environment overrides remain upstream interfaces. Installed native/FFI checks exercise both integrations. |
| Public tools/packages | Standalone cpphs, mcabal and compiled base-package distribution remain on #495. No shipped generated C/package payload is used to stand in for their missing source. |
| Alternate targets | TCC and Emscripten/Web need their own declared compatible providers and checked profiles on #495. Windows/other architectures are outside this native x86_64 GNU/Linux profile. No RISC-V port is claimed. |
| Optional counters | WANT_KPERF CPU/kernel-permission qualification remains public-profile work on #495; upstream default is retained. |
| FFI limits | C import/export are supported. Wrapper/dynamic imports are unimplemented upstream; JavaScript FFI requires the Emscripten target. |
| Notices/docs | Preserve Apache2 root license, bundled source MIT/BSD/public-domain notices, upstream README and compiler documentation. |

The source archive omits cpphs's pinned source gitlink
`3ec065411afb499f4c73d74be0e70e2454d0ed29`. MicroCabal is named in upstream
metadata but has no gitlink in this tag: its source needs an independently
verified compatible pin before the public tool distribution can be rebuilt.
These are actionable public integration prerequisites, not reasons to consume
their shipped generated artifacts.

Install production programs and data before the artifact split. Finalization
copies the artifact, relocates declared prefixes and repairs owned ELF runtime
paths. The in-place layout lets installed `mhs` find its own library, runtime
and configuration without an ambient MHSDIR. Default package configuration
excludes ambient home package databases; explicit caller overrides remain.

Automatic CI owns compilation and three installed checks: language/Integer/UTF8
and combinator execution; declared CPP/hsc2hs plus native C FFI compilation;
and source self-recompilation. Full public coverage stays open on #495 after
this prerequisite lands.

## Scoped native allocation cleanup

The GHC Directory profile uses scoped stat buffers and UTF-8 C path strings.
Pinned MicroHs `allocaBytes` and the four scoped C-string helpers free their
allocations only after normal callback return, so a filesystem exception leaks
the corresponding buffer. Use the existing masked
`Control.Exception.Internal.bracket` to release them on both return and
exception while rethrowing the original exception. That internal module has no
dependency on these allocation/string modules; its existing SOURCE Typeable
boundary is retained. No new runtime primitive or exception mechanism is added.

The existing native leaf uses a test-only GNU linker wrapper to observe the
libc `free` of the exact pointer supplied to each callback. It checks normal
return values, actual release on exceptions and all original `IOException`
fields. The wrapper always delegates actual deallocation to libc; it does not
perform missing cleanup itself. Existing native/serialized assertions and
stdout 42 remain. The test-only observer is used only in the native executable,
and no external FFI table is added to the serialized runtime.

The separate pinned `withCStringLen` encoding choice still uses
`newCAStringLen`; this cleanup repair preserves that behavior. Its non-ASCII
encoding correction, allocation-failure validation and broader memory/profile
qualification remain outstanding on #495.

## Signed microsecond storage for old-time

Catalogue371 reaches old-time1.1.1.0's genuine `struct timeval` reader, then
finds that MicroHs declares the Int-backed `CSUSeconds` type without a
`Storable` instance. `CTime` and `CClock` already have instances. Add the missing
signed microsecond instance in the owning `Foreign.Storable` module, retaining
the consumer's actual field type and its clock/range assertions.

This instance uses MicroHs's existing signed-word storage primitives and is
qualified on the selected x86_64 GNU/Linux profile. The native check measures
`suseconds_t` size/alignment/signedness and `struct timeval` offsets with the
declared C headers; it cross-checks the field through the existing C-long FFI
and verifies the adjacent `time_t` survives writes. Both native and serialized
checks exercise negative and positive values beyond 32 bits, element offsets
and byte offsets using the actual header facts. No new runtime primitive is
needed. This does not claim `CUSeconds` storage or another platform's layout:
the pinned Word-backed unsigned wrapper and broader C-type qualification
remain outstanding on #495.

## ByteString reads for lazy file consumers

Catalogue352 reaches the pinned `Data.ByteString.hGetSome` stub through Parsec
3.1.18.0's actual lazy ByteString file helper. Its strict ByteString and both
Text helpers use other implemented IO paths. Retain all four consumer checks
and repair the strict ByteString provider that owns the missing operation.

For a positive bound, read one byte through the existing binary `hGet` path.
This is a conservative portable chunk: the pinned BFILE interface has no
readiness operation, and its FILE block reader uses `fread`, which can wait to
fill the request while a pipe writer remains open. Delegating the whole bound
to `hGet` would violate the only-wait-for-some-input contract. Zero returns
empty without touching the handle; a negative bound raises an `InvalidArgument`
IO error identifying that handle. EOF returns empty and leaves the caller's
handle open. Lazy `hGetContents` retains its existing ownership and EOF close.

This patch introduces no new runtime primitive or platform assumption. Its
one-byte chunks favor correct blocking behavior over bulk throughput; a future
larger-chunk implementation needs an actual runtime availability interface.
The native smoke leaf now checks bounded binary reads (including NUL and high
bytes), zero/negative counts, EOF/handle ownership, lazy file reconstruction
beyond the default request size, and a pipe handshake whose writer stays open
until the first partial read returns. Both the real Parsec file-helper assertion
and every prior MicroHs native assertion remain enabled in automatic CI.

## Prelude tuple instance visibility

The mtl2.3.2 consumer in catalogue332 fails at its standard
`MonadWriter w ((,) w)` instance: the required pair `Monad` instance is not
visible. Pinned upstream 0.17.0.0 already implements tuple `Functor`,
`Applicative`, `Monad`, `Foldable` and `Traversable` in
`Data.Tuple.Instances`, and TVP installs that complete file. Only
`Data.Bifunctor` and `AllOfLib` import it; ordinary Prelude users do not.

Import the existing instance module from `Data.Orphans`, which Prelude already
loads for extra instances. Use the bootstrap-safe `MiniPrelude` in the instance
module instead of its implicit Prelude import, avoiding a cycle. Keep the
upstream instance implementations, output order and evaluation behavior intact.
This is a directly required provider correction on the mtl prerequisite PR505,
not an mtl source change or an independent compiler upgrade.

The language smoke check uses an isolated Prelude-only module to exercise pair
mapping, empty output, applicative and monadic output order, folding and
traversal. The mtl effects check retains every existing assertion and adds pair
`MonadWriter` listen/censor/pass and writer/tell/listen consumers. Ordinary
automatic CI also retains the native and fixed-point compiler checks.

## Closed quantified wanted dictionaries

Catalogue333 confirms the Prelude tuple repair: mtl's classes and effects
checks pass. Its control check reaches an unfinished compiler path instead.
Instantiating upstream `liftCallCC` at `IdentityT` requires evidence for
`forall m. Monad m => Monad (IdentityT m)`. The pinned type checker's
`solveMany` has an explicit TODO for wanted forall/implication constraints and
calls `getApp` on this forall, causing `Expr.impossiblePP`. Existing code can
use given quantified dictionaries, but does not synthesize this wanted proof.

The provider patch handles closed wanted targets after checking for an exact
existing dictionary argument. Shallow-skolemize leading binders; introduce
implication assumptions under `withDict`; solve the atomic body and retain its
local dictionary bindings. Implication evidence is a real runtime dictionary
lambda. Unsolved proofs and proofs changing an outer type variable's normalized
meaning are rejected. Restore all proof-local state, keeping only the monotonic
unique supply so evidence names cannot collide.

This is deliberately scoped to targets without free inference metavariables.
Inferring outer types from quantified constraints remains unsupported compiler
work on #495. It is not a claim of full GHC QuantifiedConstraints support. Mtl's
quantified signature, generic continuation consumer and every previous
assertion remain intact.

The language smoke check executes conditional unary, tuple-context binary and
unconditional quantified Show consumers plus a closed implication whose
temporary assumption has no global instance. Two automatic compile-rejection
fixtures require ordinary missing-instance errors: a conditional instance must
not prove an unconditional forall, and an implication's temporary Show
assumption must not escape to an independent consumer. The actual mtl control
check still qualifies its generic `liftCallCC` through IdentityT.

## Quantified dictionary superclass and tuple projections

Catalogue334 passes the closed-wanted provider execution/rejection checks,
native compilation and fixed point, but mtl's control check exits139 without
identifying its compile/execution phase. Keep every assertion and add stderr
phase/assertion markers to the installed consumer so any remaining failure is
attributable in automatic CI.

Source review also confirms a separate evidence-shape defect in `expandDict'`:
given a quantified dictionary function `q`, superclass selection becomes
`(Monad$super1 q) argument` instead of `Monad$super1 (q argument)`. The old
Show fixtures have no superclass, so cannot detect this. The same incorrect
order affects tuple components of quantified evidence.

Normalize newly stripped, curried implication arguments to the solver's single
tuple-context argument. Apply that context before selecting a superclass or
tuple component, preserving the argument lambda on each derived dictionary.
Keep evidence unchanged when no new implication is stripped and keep direct
projections for dictionaries without context. Nested implications retain their
separate original arguments while inherited context uses the existing tuple
ABI, including the unwrapped singleton convention.

The provider fixture now executes Monad-to-Applicative-to-Functor evidence, a
tuple consequent with a two-level superclass hierarchy, and nested curried
implications. Distinct parent/child method results check the selected fields.
These are focused compiler-interface consumers; mtl's real generic
continuation assertions and the existing state-scope rejection checks remain
enabled. Until the automatic control check passes, this is a confirmed source
defect repair, not a claim that CI334's otherwise unmarked crash is resolved.

## Array provider equality

The next actual library prerequisite, array-mhs #506, exposes two base-provider
defects in this pinned release. Array-mhs0.5.8.1 derives Eq for its mutable
IOArray/IOUArray wrappers, but the underlying MicroHs mutable types lack those
instances. Backport upstream c815274085ae9addaa79c002dbcb80b718672e8c pointer
equality for boxed/unboxed IO arrays and their ST wrappers. Its newer primBSsame
name is unavailable here; the existing sameByteString provides the same
underlying storage-identity operation.

Immutable Mhs.Array Eq separately compares allocation pointers, so independent
arrays with identical bounds and values compare unequal. Compare bounds and
element lists instead, preserving laziness and leaving mutable identity intact.
The array-mhs consumers exercise immutable value equality/inequality, mutable
aliases versus independent same-content allocations, shared writes, and the
0.5.8.1 wrapper instances. Existing compiler assertions remain enabled. This
is a directly required provider repair, not a compiler upgrade or an additional
binary bootstrap seed.

Consumer GNU feature flags also affect runtime C compilation. On glibc with
GNU interfaces selected, bind the runtime's POSIX `strerror_r` wrapper to
glibc's exported POSIX entry point; retain the ordinary API on other branches.
This preserves integer status, caller-buffer output and short-buffer errors.
The installed native check exercises successful text/status, ERANGE for a short
buffer and the Haskell `errnoToIOError` description, alongside GNU credential
visibility, preprocessing and the existing C binding.

## Lazy Text provider repair

Polyparse's Text consumer exposed a pinned upstream 0.17.0.0 defect in catalogue
319: `Data.Text.Lazy` exports `span` and `break` but defines neither, so they
accidentally re-export MiniPrelude's list functions. The upstream and previously
installed TVP module are identical; Polyparse's Text/StateText signatures are
correct. Repair the provider rather than change the consumer's Text interface.

The source patch hides the list names and implements lazy Text splitting over
strict chunks, using the existing UTF8-aware `Data.Text.span`. A lazy recursive
pair keeps the matching prefix productive without forcing later input; a
nonempty suffix retains the untouched tail. `break` uses the complementary
predicate. This is a directly required source-library correction, not a new
compiler generation or a separate package migration.

The existing language smoke check now qualifies both Text-typed functions,
empty/no/all matches, Unicode, splits inside and between chunks, and consuming
only a prefix when the later input is undefined. Polyparse's automatic streams
check keeps its original Text/StateText assertions and adds no-match, exact
failure/state/remainder and Unicode-reparse coverage. All three compiler checks
and all three Polyparse consumers remain enabled in ordinary automatic CI.

## cpphs UTC compatibility provider

The next cpphs1.20.9 source prerequisite (#499) needs __DATE__/__TIME__ from
this package's private cpphscompat modules. Upstream Format.hs ignores locale
and format and prints epoch seconds; TimeCompat.defaultTimeLocale is undefined.
Replace those stubs in the owning provider, retaining both locale interfaces.
The English UTC compatibility formatter supports exactly the required
%d/%b/%Y/%H/%M/%S fields, literals and %%; other directives fail explicitly.
It is not a public time-package implementation or ABI. The existing Clock
module converts the native POSIX gettimeofday microsecond clock to seconds.

Gregorian conversion uses bounded 400-year cycles with floor divMod so dates
before1970 and leap-century boundaries behave correctly. The existing language
smoke adds nine deterministic independent datetime-oracle vectors, including
1900/2000/2100/2400, pre1970, midnight and the two default locale interfaces.
The cpphs CLI/API checks exercise actual quoted UTC date/time macros. Keep all
existing MicroHs assertions and native/fixedpoint checks enabled.

## Kind-correct Data deriving

The transformer prerequisite (#502, PR503) exposed a source compiler defect in
catalogue326. Data deriving selected dataCast1/2 by parameter count, although
their rank-polymorphic arguments require Data dictionaries for all parameters.
The inferred context supplied only Typeable for a phantom parameter. Constant's
GHC profile is polymorphic in that absent parameter's kind, so forcing Data on
it would also narrow the upstream interface.

Select casts using the complete, kind-checked constructor kind in typeTable,
matching GHC's exact Type -> Type / Type -> Type -> Type rule. For those two
kinds infer the required Data contexts even for phantoms. Other kinds retain
the existing field Data and parameter Typeable contexts and the class's real
default Nothing methods. Standalone deriving still respects its stated context.
Look up the resolved declaration independently of import aliases/reexports.
Preserve the primitive pair's working cast: MicroHs shares its kind metadata
with constraint tuples, while a Data instance necessarily selects value types.
This changes only Data deriving and its lookup, without replacing instances
or cast functions.

The existing installed language check retains its assertions and adds reflection
through a phantom with no Data instance and a higher-kinded phantom, successful
unary/binary phantom casts, rejection of a distinct constructor and the default
cast behavior for a polymorphic constructor, plus the existing pair cast.
The transformer consumer keeps its
constructor/child assertions. Native and compiler fixed-point checks stay enabled;
all compilation and execution remain in the ordinary automatic catalogue run.

## Deserializer GC roots

Catalogue327 passed all three transformer consumers and the MicroHs native and
fixed-point checks, but its combinator language check failed with `ERR: set_IND`.
That check also covers serialized-image execution; the earlier log did not mark
individual commands, so retain stderr stage labels for precise diagnosis.

Backport upstream [50ddca7b01c8e0e3fb103608a187c325942e7db6](https://github.com/augustss/MicroHs/commit/50ddca7b01c8e0e3fb103608a187c325942e7db6),
"Make GC during deserialization work". Its label table was not a collector root:
GC could redirect stack references past a forward-reference indirection or to a
permanent node, free the original node, and leave the table pointing at it.
Mark/update every active label entry during GC. Register and clear the parse
context on success and parse failure, collect before checking free space, and
protect the parsed result before allocating the returned IO pair. The existing
GCCHECKSAVE and collector interfaces suffice; no runtime generation upgrade is
needed. The patch has exactly upstream's added/removed lines, adapted only to
the pinned runtime's stack traversal context.

Keep the language source, Data/cast assertions, serialized execution and compiler
runner unchanged. Native, fixed-point and dependent package checks remain enabled.
Do not disable collection or enlarge the heap to mask the stale-root defect.
Runtime qualification of this backport belongs to the new automatic CI head.

Catalogue328 confirms that compilation completes, but standalone mhseval still
fails while executing the serialized image. The upstream GC repair does not
resolve that remaining failure. Preserve the exact language source and assertions
while adding failure-only diagnostics to set_IND: retain its fatal non-node
destination check and report the caller's runtime source line plus virtual tag.
The macro captures the actual call site, including SETIND/GOIND reductions, so
the automatic CI log can distinguish parser, collector and evaluator updates.
Successful updates and quiet configurations retain their behavior. The issue
stays open; this diagnostic change does not claim a repaired runtime or passing
language check. Do not remove the failed serialized execution or its Data tests.

Catalogue329 identifies the invalid update as T_K at the dense-case V_LOOKD
marker (runtime line6182, virtual tag21). The generated `dataCastN = gcastN`
method relies on higher-rank argument adaptation. MicroHs's subsCheckFun checks
that adaptation but discards the resulting expression, forwarding the ranked
dictionary-taking witness unchanged. The Unary fixture erases Box, leaving
`K Unary`; trying to match that function as a constructor explains the trace.

Generate `dataCastN f = gcastN f`, matching GHC's Data deriver. Explicit
application uses MicroHs's ordinary argument checking and dictionary insertion.
Keep the kind/context repair and every original witness/constructor assertion.
Do not guard away the invalid update or change the runtime's argument count:
that would not restore the missing dictionary application. Broader higher-rank
subsumption adaptation remains compiler work on #495; this repair qualifies the
complete generated Data interface through the unchanged installed consumers.

## Applicative lifting and containers sorting

Catalogue340 compiled the containers consumers, then sequence sorting stopped
making progress at the three-element stable-sort assertion. Both supported
containers eras define their internal State Functor with `fmap = liftA` and
an independent monadic Applicative application. MicroHs instead implemented
`liftA f a = f <$> a`, recursively re-entering that same `fmap`.

Define the owning `Control.Applicative.liftA` through `pure f <*> a`. The existing
language smoke adds an independent Applicative whose Functor uses `liftA` and
checks values and effect order through fmap/liftA/liftA2/liftA3, in both serialized
and compiler-runner execution. Keep the containers stable-sort and ordinary-sort
assertions as installed consumer coverage. Runtime qualification of this repair
belongs to the new automatic CI head.

## Record-update inference and Happy attributes

Catalogue346 builds the complete Happy1.21 generator and passes its ordinary and
four-mode GLR consumers, but its attribute consumer fails at the generated
unannotated lambda/local-let update `r { count = 0, value = [] }`. Happy declares
the fields as Int and String. MicroHs lowers a monomorphic update to overloaded
SetField, whose functional dependency determines the field type only after the
record type is known; it loses the ordinary unique-label owner context.

For an unresolved scrutinee and expected type, use a genuine unique selector's
monomorphic data/newtype owner to check the scrutinee before the existing
SetField lowering. Known or rigid types and ambiguous labels retain their
existing behavior. Do not expand additional constructor cases: SetField preserves
partial-field errors and selectors whose constructors are hidden. Existing
polymorphic/type-changing, nested and actual record-dot paths remain intact.

The language smoke retains all prior assertions and adds the actual unannotated
numeric/list update shape through exported selectors with a hidden constructor,
unmodified-field laziness, partial-field success/error, type-changing updates,
nested selection and typed/custom/rigid-polymorphic dictionaries. Both serialized
and compiler-runner execution exercise these checks. Happy's grammar and every
ordinary/GLR/attribute assertion remain unchanged. Runtime qualification awaits
the new automatic CI head; broader MicroHs profiles remain on #495.

Catalogue347 completes Happy1.21's ordinary, GLR and both attribute modes, plus
MicroHs native and fixed-point checks. The provider language check then exposes
a separate missing built-in export at its unchanged nested update: generated
code refers to B@.hasField, but Mhs.Builtin imports only HasField, SetField and
composeSet from Data.Records. The automatic module explicitly promises to expose
compiler-generated identifiers, and the upstream language manual supports nested
updates. Add the existing hasField to this import/re-export. Preserve its body,
the lowering and every consumer fixture/import/assertion; do not make consumers
work around an incomplete automatic built-in environment. Qualification of this
repair awaits automatic CI; catalogue347's overall result remains failed.

## Process exit status for hsc2hs

The historical hsc2hs prerequisite exposes an owning `System.Process.system`
defect: the pinned provider returns the raw libc `system()` wait status as
`ExitFailure`. On POSIX, `exit 7` therefore appears as `ExitFailure 1792`;
forwarding that value through `exitWith` can turn a failed compiler or linker
into a process exit status of zero. `System.Cmd.system` duplicates the bug.

Keep the libc call and check its `-1` error with `throwErrnoIfMinus1` immediately.
On POSIX, decode using the actual `WIFEXITED`/`WEXITSTATUS` and
`WIFSIGNALED`/`WTERMSIG` macros from `sys/wait.h`. Signal termination is
`ExitFailure (-signal)`; an unexpected wait state raises an IO error. Preserve
the native Windows branch, whose libc `system()` already returns an exit code.
The old `System.Cmd` module re-exports this same implementation.

The four one-argument macro wrappers are explicitly registered in both the
compiler's builtin-FFI name list and the runtime FFI table. Header-qualified
macros alone would work for a generated native C caller while leaving the
serialized evaluator unable to resolve their names. The native smoke leaf
therefore runs the same exit-0/7/125/255 and signal checks natively and from a
serialized image, checks the old-module equivalence, and verifies that a
decoded failure forwarded through `exitWith` really exits7. SIGTERM is obtained
from the native header, rather than assuming a signal number or wait-status bit
layout. The leaf retains output42 and every existing assertion; language and
fixed-point leaves remain unchanged.

## C char/short Storable runtime entries

Catalogue 357 reaches `ERR: FFI unknown poke_ushort` through hsc2hs 0.65's
installed ABI consumer. The pinned `Foreign.Storable` imports, compiler builtin
FFI list, raw C functions and typed runtime wrappers already agree on the C
char/short operations. The runtime lookup table alone omits all ten
`peek_`/`poke_` entries for `char`, `schar`, `uchar`, `short` and `ushort`.
Register those existing wrappers with their existing one-/two-argument arities.
An audit of all 54 `Foreign.Storable` foreign imports finds no other missing
table entries after this repair; native float/int64 feature guards are retained.

The existing native smoke leaf now round-trips both bounds of `CChar`, `CSChar`,
`CUChar`, `CShort` and `CUShort`, including element and byte offsets and adjacent
values. Its `.hsc` caller obtains signedness, bounds and sizes from the actual
`limits.h` and C types. The same facts and checks run in the serialized image,
so both native and serialized runtime lookup exercise every restored entry.
The leaf retains output 42 and every prior process, ByteString and errno
assertion; the hsc2hs ABI consumer keeps its original interface checks.

## Seekable file interfaces for GHC construction

GHC6.2.2 `ghc/compiler/utils/Binary.hs` uses `hSeek` to revisit interface-file
offsets. The pinned MicroHs source defines SeekMode but has no hSeek/hTell and
always returns False from hIsSeekable. Supply those real public interfaces in
System.IO instead of adopting the reference bootstrap's throwing IO shim.
Keep the already functioning hFileSize and every earlier repair.

AbsoluteSeek, RelativeSeek and SeekFromEnd use actual byte positions and wide
native file offsets. Reject offsets outside Int64 and closed/semi-closed
handles through typed IO errors before calling the runtime. Runtime failures
retain the actual errno and handle context. Register seekb/tellb/seekableb in
both the compiler's FFI-name set and the native/serialized runtime table.

The original FILE, descriptor, byte-buffer and UTF8 layers provide the actual
operations. Account for stdio buffering, descriptor pushback, unread byte
buffers and UTF8 lookahead/prefetch. Track the bytes actually consumed by the
decoder: raw NUL and modified UTF8 NUL have different widths despite producing
the same Char. Relative seeking starts from the logical position. Invalidate
transducer caches only after a successful underlying seek.

Capability queries must not flush pending output or consume input. A buffered
writer's position query may flush checked pending writes before observing the
actual endpoint position; this also handles append descriptors without guessing
their post-write offsets. Initialize every new optional method slot in all
17 stream constructors. Stateful compression/newline/internal-memory streams
without random-access support remain explicitly nonseekable. Byte buffering
belongs below UTF8 decoding; buffering decoded code points as bytes is not a
qualified positioning interface.

Restore the public Transducers.addBuffer call boundary as well: its original
foreign declaration reverses the actual C/runtime pointer and size arguments.
Keep the public BufferMode API and adapt its calls to the real pointer-first
ABI. A zero-byte-buffer write forwards once and returns, instead of falling
through into a null buffer. Exercise NoBuffering, line/default/explicit block
buffering and that zero-size passthrough through the actual public helper.

The existing native leaf exercises the same small SeekChecks module natively
and through the serialized evaluator, retaining output42 and all earlier
assertions. Check GHC-style binary backpatching, all three seek modes, real
descriptor/buffer/text streams, wide sparse offsets, EOF and lookahead recovery,
closed/range/pipe errors and nonmutating capability queries. Derive open flags
from the actual native header and pass those facts to the serialized runner.

This is a directed owner repair on #495 for GHC #491 under the original #473
claim. It does not claim complete System.IO conformance: timestamp/signal
providers and the honest GHC source port remain required, and the pinned
hSetBuffering/hGetBuffering facade stubs are broader outstanding #495 work.
The GHC recipe must use the actual provider as it is assembled, then continue
the native compiler/library/runtime chain and ShellCheck source/development
consumer migration. No fake GHC macro, additional compiler seed or consumer
failure suppression is introduced.

## Scheduled interrupt callbacks for GHC construction

GHC6.2.2 `Panic.installSignalHandlers` needs actual SIGINT/SIGQUIT callbacks
which can `throwTo` the compiler's main thread. The reference source port's
ignored handlers do not provide that behavior. This repair belongs to the
runtime that owns signal receipt, garbage-collector roots and Haskell scheduling.

The private construction module `MicroHs.Runtime.Signal` exposes opaque `Signal`
values `sigINT`/`sigQUIT`, `Handler` constructors `Default`, `Ignore`, `Catch` and
`CatchOnce`, `installHandler` returning the previous handler, and `raiseSignal`.
Selectors map to the actual native signal constants; they are not guessed signal
numbers. `Default` deliberately preserves the existing MicroHs SIGINT
`UserInterrupt` to the main thread, while SIGQUIT uses the operating system's
native default disposition. After the private API is used, nonignored SIGINT is
a potential scheduler wakeup even in Default mode; both ignored signals retain
the existing deadlock rule. This private interface is not a claim to implement
the complete `unix` package's `System.Posix.Signals` ABI or signal-mask API.

Native signal receipt must only record `sig_atomic_t` pending flags and write
the nonblocking close-on-exec wakeup pipe, preserving errno. Normal evaluator
safe points dispatch handlers onto separate Haskell threads through the existing
scheduler. Installed actions are rooted through the existing StablePtr table;
replacement returns the previous action, and one-shot callbacks relinquish their
installation root only after the new thread owns the action. No Haskell code or
heap allocation runs from the operating-system signal handler, and no dynamic
or wrapper foreign import is introduced.

The wakeup integrates with the actual poll/deadlock path, including a main
thread blocked only on an empty MVar. Native and serialized consumers use the
same registered runtime interfaces. The existing native test leaf retains stdout
42 and every earlier assertion. It additionally checks handler replacement and
restoration, independent callback threads, masking state, repeated moving GC,
one-shot behavior and both selected signals. An external Python controller
sends actual signals after explicit readiness handshakes: MVar-only wakeup,
callback `throwTo` with the original IOException, ignored signals, builtin and
explicit SIGINT defaults, and real SIGQUIT termination without a core file.
Exception readiness transitions are masked until the catch frame is installed.
All child waits are bounded; production compilation is not timed by that bound.

The selected GNU/Linux construction profile is the qualification target.
Unsupported runtime/platform configurations must fail truthfully rather than
install successful no-op handlers. Dispatch occurs at evaluator safe points or
poll wakeups; this does not newly make blocking foreign calls interruptible. Broader POSIX signal APIs, additional signal
sets and public platform profiles remain on #495. The GHC source port on #491
must explicitly select this real interface and continue its compiler data,
target configuration, native runtime and library stages. The primary #473
ShellCheck source/development migration remains open.

These are source and intended-interface facts; ordinary automatic CI must qualify
the new runtime and installed consumers before any pass or merge is claimed.

## Typed RTS asynchronous exceptions

CI380 builds the signal runtime, passes its existing language (including serialized language)
and fixed-point checks, and reaches the installed native signal consumers. The
callback/GC/restoration/one-shot, MVar-only SIGINT/SIGQUIT wakeup and actual
IOException throwTo checks pass. The unchanged builtin SIGINT check then exits
with an uncaught UserInterrupt despite an installed typed AsyncException catch.

The owning Control.Exception.Internal.rtsExn translator constructs
SomeException UserInterrupt directly, while AsyncException's existing Exception
instance uses a SomeAsyncException wrapper. The same defect affects its raw RTS
StackOverflow, HeapOverflow and ThreadKilled tags. Translate those four cases
through their actual toException instance, preserving their constructors, raw
RTS enum order, all other mappings and the signal implementation.

Keep the original real OS-signal AsyncException checks. Additional native and
serialized consumers catch the same externally delivered SIGINT through
SomeAsyncException and SomeException, verify its UserInterrupt identity and
rethrow into a typed catch. No synthetic interrupt, changed signal default,
unchecked catch-all success or runtime handler suppression replaces those
assertions. Runtime qualification of this base-library repair remains pending
ordinary automatic CI on the updated head.

## Checked raw buffer I/O for GHC construction

GHC6.2.2's existing `Pretty.lhs` literal-output path calls `hPutBuf`; its
`Binary` and `StringBuffer` source port also needs actual byte transfers.
The selected MicroHs0.17 provider already exports `hGetBuf` and `hPutBuf`,
but its unsigned C counts do not match the signed Haskell interface, negative
counts are unchecked, and the write result is discarded. Text handles also
route block operations through character decoding/encoding. These are defects
in the existing provider interface, not missing standalone packages.

The exact CI381 provider's signed cache artifact contains the reviewed
22-patch baseline: `lib/System/IO/Base.hs` SHA256
`e1821865aca2d40d2fbbdbfd45688ef5c382f7dfcccead6950aa6fa453e21112`
and `src/runtime/bfile.c` SHA256
`28223eef10ed6f4348644f2c8ae27783c6a9b3631a946a05520eaa43776bd96f`.
Keep the original runtime stream ABI for its internal callers and provide
checked buffer operations through matching native and serialized entries.

| Existing interface | Required behavior |
| --- | --- |
| `hGetBuf` | Read raw bytes until the requested count or actual EOF; distinguish an I/O failure from EOF and retain partial-read progress. |
| `hPutBuf` | Preserve all raw bytes, account for short writes and report native write failures. |
| Counts and handles | Reject negative counts before accessing memory, allow zero without accessing memory or the stream, and retain typed mode/closed-handle errors. |
| Text and buffered handles | Preserve the original bytes of decoded lookahead, pending malformed sequences and buffered read-ahead, including partial raw replay and logical byte positions. |
| `hFlush` and `hClose` | Report deferred output/finalization failures and release an owned stream once, including when close reports an error. |
| Existing transducers | Preserve their stream transformations and error propagation; raw buffer transfer bypasses the text encoding layer. |

The existing three installed test leaves remain the automatic qualification
scope. Native and serialized consumers exercise text/binary FILE and FD
endpoints, buffered and UTF8 layers, 8192-byte raw roundtrips and backpatching,
NUL/high-byte and malformed lookahead, memory canaries, invalid counts,
mode/closed-handle errors and genuine filesystem failures. A bounded external
pipe controller supplies a request in two parts and closes the writer to
exercise count-or-EOF behavior on a real pipe. Existing seek, signal, allocation,
FFI, ByteString and process assertions remain intact. This source repair needs
ordinary automatic CI qualification; it does not establish a built GHC compiler
or complete the source/development ShellCheck migration.

Small buffer-I/O roundtrips also retain the existing LZ77, RLE, BWT, Base64,
LZMA and CRLF transformations. The fixture includes a partial Base64 tail so
codec finalization must emit its remaining encoded bytes. The buffer-above-UTF8
order retains its existing nonseekable contract and is checked through genuine
character/raw transfers and lookahead; the existing seek exclusions remain.

## Checked EOF for GHC binary input

CI391 reaches GHC6.2.2 `Binary.isEOFBin`, whose file-backed branch calls
`hIsEOF`. The pinned MicroHs provider does not supply that public interface.
Add `hIsEOF` and its standard-input convenience `isEOF` to `System.IO.Base`,
re-exported by `System.IO`, with a checked native stream probe registered for
both compiled and serialized consumers. GHC retains its original EOF call.

The probe preserves unread data and logical byte positions, including raw NUL,
malformed UTF8, decoded lookahead and split pending bytes. It checks transformed
streams at their logical end, works on nonseekable pipes, and reports native
read failures and invalid handle modes through the existing checked I/O error
path. It does not infer EOF from file size or decode text to look ahead.

The existing native test leaf exercises repeated probes around its raw-byte,
text, buffer and six codec checks, real pipe input, and typed closed/mode and
directory-read errors; the same fixture runs in the serialized runtime.
GHC's existing binary leaf additionally checks `isEOFBin` before and after its
all-byte file roundtrip. These checks await normal automatic CI on this change.

## Process composition with the classic Directory provider

CI394 exposes a source-era mismatch: MicroHs's `System.Process.readProcess`
uses `getTemporaryDirectory`, but the complete GHC6.2.2 `System.Directory`
provider predates that API. Its 13 authored actions are present; this is not
a missing export from that pinned source.

Move MicroHs's existing temporary-directory function unchanged into the private
`MicroHs.Internal.TemporaryDirectory` module. The ordinary MicroHs Directory
module re-exports it, while Process imports it directly and obtains `removeFile`
from the selected filesystem provider. This preserves the public MicroHs API,
the exact environment precedence and platform branches, and the original
process implementation without adding APIs to the classic Directory source.

The existing native and serialized process fixtures check temporary-directory
selection and a real `readProcess` stdin/output roundtrip. The classic Directory
paths fixture runs that same process interface against its complete installed
source provider. Automatic CI must qualify this composition before a pass is
claimed.
