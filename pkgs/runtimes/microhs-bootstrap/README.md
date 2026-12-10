# Source-built MicroHs construction profile

This family provides the deliberate `compiler-bootstrap` profile of MicroHs
0.17.0.0 for the source Haskell ladder in [#491](https://github.com/trayanr/tvp/issues/491)
and ShellCheck [#473](https://github.com/trayanr/tvp/issues/473). Full public
MicroHs profiles and distribution tools remain on
[#495](https://github.com/trayanr/tvp/issues/495).

The official `v0.17.0.0` tag identifies commit
`3346ca96fad1c701c55dd263b01975969a676278`. Its 3,856,104-byte archive has
SHA256 `69332175c632fb98f99f1fd757fc2421a656c4f30fdfc2e82986bb4d8de659e9`.
Version/hash and official tag discovery are declared in [default.nix](default.nix).

## Source construction

The construction route follows **Andrea Bedini's**
[ghc-bootstrap MicroHs procedure](https://github.com/andreabedini/ghc-bootstrap/tree/5ae701d7bc208637aee225dfd11d606718cf218c/mhs).
[Haskell bootstrap attribution](../../../bootstrap/haskell/README.md) retains the
reference license and provenance. MicroHs and its bundled sources retain their
own Apache2, MIT, BSD and public-domain notices.

TVP's source-owned C chain and `hugs-bootstrap_2006_09` are the declared initial
providers. No downloaded Haskell compiler or Nixpkgs Haskell closure is used.
[build.nix](build.nix) owns the complete procedure:

1. Delete the shipped `generated/` tree, including compiler C, serialized base
   package and JavaScript, and the precompiled Web JavaScript/Wasm payloads.
   Regenerate `MachDeps.h` from its source with the declared C compiler.
2. Hugs interprets MicroHs's Haskell sources and emits fresh `hmhs.c`; the
   declared C compiler builds the first native compiler.
3. That compiler recompiles the same Haskell sources into fresh `mhs.c`, which
   becomes installed `mhs`. Build the combinator evaluator `mhseval` from source.
4. The installed fixed-point check recompiles those sources again and compares
   its generated C byte-for-byte with generation 2.

MicroHs0.17 supplies its own Hugs compatibility modules. Hugs construction omits
`-z`, since that compatibility layer does not implement compression, and raises
its process stack limit. Native generations retain the same relative module
paths and clear package lookup; source locations occur in generated error text.
This qualifies a source fixed point, not identity with release-generated C.

Native Unix/LTO/x86/debug configurations name the declared C compiler. CPP and
`.hsc` defaults name Hugs's source-built `cpphs-hugs` and `hsc2hs-hugs`; upstream
explicit environment overrides remain available. The default package path omits
ambient home package databases. Installed programs locate their own sources,
libraries, runtime and configuration without ambient `MHSDIR`.

Compilation and installation precede the artifact split. Finalization copies
that artifact, relocates declared prefixes and repairs owned ELF runtime paths.
The output retains compiler/runtime/library sources, upstream README and manual,
generation-2 C and applicable source notices.

## Current interfaces

| Interface | Construction scope |
| --- | --- |
| Programs and sources | Native `mhs`, `mhseval`, library/compiler/runtime sources and upstream language extensions |
| Integer runtime | Bundled portable imath |
| Native Unix defaults | Concurrency/STM, sockets/nonblocking IO, UTF8, math, files/directories/time, serialization/compression, profiling ticks and bundled native line editing |
| Tool integration | Declared C compiler, CPP and hsc2hs; explicit environment-driven target remains selectable |
| FFI | C import/export in the selected native profile; registered runtime entries also support serialized consumers |

Compatibility changes and their owning provider reasons are recorded alongside
the patch files in [default.nix](default.nix). They preserve these contracts:

- **Compiler and dictionaries:** kind-correct `Data` deriving retains real cast
  methods and required contexts, including phantom parameters. Closed quantified
  wanted proofs use scoped assumptions and runtime dictionary lambdas;
  superclass/tuple projections apply context before selecting dictionary fields.
  Unique-label record updates preserve hidden constructors, partial-field errors
  and overloaded/type-changing paths; generated nested updates see `hasField`.
- **Prelude and containers:** expose existing tuple instances without a Prelude
  cycle; immutable arrays compare bounds/values while mutable arrays compare
  identity. `liftA` uses independent Applicative application, preserving stable
  sorting and effect order. Deserializer label entries and results remain GC
  roots; invalid indirection assertions retain failure-only diagnostics.
- **Text and bytes:** lazy Text `span`/`break` are UTF8-aware and productive over
  chunks. ByteString `hGetSome` waits for at most the first byte, handles
  zero/negative counts and EOF, and preserves handle ownership. The conservative
  one-byte chunk avoids waiting to fill a request while a pipe writer stays open.
- **Processes and time:** POSIX `system()` statuses use actual wait macros,
  preserving exit codes, signal termination and native errors. `System.Cmd`
  shares that implementation. A private temporary-directory provider lets
  Process compose with the older complete GHC Directory API. The private cpphs
  compatibility formatter supplies English UTC date/time fields and `%%`, with
  pre-epoch/leap-century Gregorian conversion; other directives fail explicitly.
- **Native scalar and allocation interfaces:** register existing C char/short
  Storable runtime entries and signed `CSUSeconds` storage using measured native
  layout. Scoped allocation and C-string helpers use masked `bracket`, releasing
  actual native allocations on callback exceptions and retaining typed errors.
- **Positioning and buffering:** real `hSeek`/`hTell`/`hIsSeekable` account for
  FILE/FD buffers, raw-byte pushback and UTF8 lookahead. Logical byte positions,
  wide offsets and typed errors are retained. Capability queries do not consume
  input or flush output; unsupported transformed streams stay nonseekable.
  Public transducer buffering uses the actual pointer/size ABI, including
  zero-size passthrough.
- **Raw transfers and EOF:** `hGetBuf` reads raw bytes until count or actual EOF;
  `hPutBuf` accounts for short writes and errors. Signed counts, handle modes,
  lookahead replay, transformed streams and checked flush/close are preserved.
  `hIsEOF`/`isEOF` use a nonconsuming checked probe, including nonseekable pipes;
  file size and text decoding do not stand in for EOF.
- **Signals and exceptions:** private `MicroHs.Runtime.Signal` supports actual
  SIGINT/SIGQUIT, `Default`/`Ignore`/`Catch`/`CatchOnce`, previous-handler return
  and `raiseSignal`. Native handlers record `sig_atomic_t` flags and wake a
  nonblocking close-on-exec pipe; evaluator safe points schedule rooted Haskell
  callbacks. Default SIGINT retains `UserInterrupt`; SIGQUIT retains the native
  default disposition. Raw RTS asynchronous exceptions use their real
  `Exception` instances, preserving typed catches and rethrows.

## Installed checks

The three named checks in [tests/default.nix](tests/default.nix) exercise the
installed output. Ordinary CI owns compilation and execution:

| Check | Focused scope |
| --- | --- |
| `language` | Version, Integer/UTF8, tuple/array/Text and compiler-interface consumers, native compiler-runner and serialized execution, plus rejection of invalid quantified evidence and escaping assumptions |
| `native` | Declared CPP/hsc2hs and C FFI, process status, scalar ABI, allocation cleanup, byte/seek/raw-IO/EOF behavior and real bounded OS-signal/pipe handshakes, natively and serialized |
| `fixedpoint` | Fresh source self-recompilation and exact comparison with installed generation-2 C |

Native test-only allocation observers delegate deallocation to libc; they do not
supply missing production cleanup. Native/serialized interfaces use matching
registered runtime entries. Actual C headers provide scalar sizes, offsets,
limits and signal values. Existing consumer assertions remain active. Passing
these checks does not claim a full upstream regression suite or full public
MicroHs qualification; validation evidence belongs to the exact PR head.

## Outstanding profiles and limitations

The following remain actionable work on #495:

- Separately selectable GMP Integer backend; imath and GMP cannot coexist in one
  runtime. Standalone cpphs, mcabal and compiled base-package distribution also
  need complete source construction. The archive omits cpphs's pinned source
  gitlink `3ec065411afb499f4c73d74be0e70e2454d0ed29`; MicroCabal has no gitlink in
  this tag and needs an independently verified compatible source pin.
- Declared compatible TCC and Emscripten/Web providers/profiles, and WANT_KPERF
  CPU/kernel-permission qualification. Windows/other architectures are outside
  this native x86_64 GNU/Linux profile; no RISC-V port is claimed.
- Wrapper/dynamic C foreign imports are unimplemented upstream. JavaScript FFI
  requires Emscripten. Native UTF8 line editing adds no readline/haskeline input.
- Quantified proofs with free outer inference metavariables and broader
  higher-rank subsumption adaptation remain unsupported compiler work.
- `withCStringLen` retains the pinned `newCAStringLen` encoding choice; its
  non-ASCII correction, allocation-failure validation and broader memory/profile
  qualification remain. Word-backed unsigned `CUSeconds` storage and other C
  layouts are not qualified by the signed GNU LP64 checks.
- The pinned `hSetBuffering`/`hGetBuffering` facade stubs remain broader System.IO
  work. Larger ByteString partial-read chunks need a genuine availability
  interface; raw IO and seeking repairs do not claim complete System.IO conformance.
- The private two-signal interface does not implement the complete POSIX signal
  or mask API. Dispatch at safe points/poll wakeups does not make blocking foreign
  calls interruptible. Unsupported runtime/platform configurations must fail
  rather than install successful no-op handlers.

Source history and per-head CI evidence are retained in
[the family Git history](https://github.com/trayanr/tvp/commits/master/pkgs/runtimes/microhs-bootstrap)
and [the integration PR](https://github.com/trayanr/tvp/pull/548), rather than
repeated as chronological repair sections here. The subsequent native GHC,
libraries and ShellCheck source/development path remain separate qualification.
