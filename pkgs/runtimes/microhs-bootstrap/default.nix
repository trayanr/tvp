{ tvp, ... }:
let
  pname = "microhs-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-posix-strerror-r.patch;
            reason = "Preserve the runtime's POSIX strerror_r integer-status and caller-buffer interface when consumer C flags enable glibc's GNU pointer-returning variant.";
          }
          {
            file = ./patches/0002-lazy-text-span.patch;
            reason = "Implement the pinned upstream lazy Text span/break interface instead of accidentally re-exporting MiniPrelude's list functions; preserve Polyparse's Text and StateText APIs.";
          }
          {
            file = ./patches/0003-cpphs-utc-time.patch;
            reason = "Replace the cpphscompat epoch-string and undefined-locale stubs with the English UTC formatting required by cpphs __DATE__/__TIME__; preserve both defaultTimeLocale interfaces.";
          }
          {
            file = ./patches/0004-data-deriving-kind.patch;
            reason = "Select derived Data casts by constructor kind, infer their required phantom Data contexts and bind/apply ranked witnesses explicitly so their dictionaries are instantiated; preserve Constant reflection and working unary/binary/pair casts.";
          }
          {
            file = ./patches/0005-deserializer-gc-roots.patch;
            reason = "Backport upstream 50ddca7b01c8e0e3fb103608a187c325942e7db6: retain and update deserializer label-table GC roots and protect the parsed result, preserving the serialized language execution that failed with set_IND in CI327.";
          }
          {
            file = ./patches/0006-indirection-diagnostics.patch;
            reason = "Locate the remaining CI328 serialized-runtime failure by reporting the invalid indirection's caller line and virtual tag; preserve the fatal assertion, update behavior and exact language fixture.";
          }
          {
            file = ./patches/0007-prelude-tuple-instances.patch;
            reason = "Expose the existing tuple instances through Prelude's Data.Orphans import, using MiniPrelude inside the instance module to avoid an import cycle; preserve mtl 2.3.2's pair MonadWriter superclass and ordered output.";
          }
          {
            file = ./patches/0008-closed-quantified-wanted.patch;
            reason = "Synthesize closed quantified wanted dictionaries with rigid variables, scoped assumptions and runtime dictionary lambdas; preserve mtl's generic liftCallCC constraint while preventing proof-local assumptions or outer type assignments from escaping.";
          }
          {
            file = ./patches/0009-quantified-dictionary-projections.patch;
            reason = "Normalize quantified implication contexts to the solver's tupled dictionary ABI and apply their arguments before superclass/tuple projection; preserve actual Monad/Applicative/Functor evidence used by mtl liftCallCC.";
          }
          {
            file = ./patches/0010-mutable-array-identity.patch;
            reason = "Backport upstream c815274085ae9addaa79c002dbcb80b718672e8c mutable array pointer equality, adapting unboxed identity to the pinned sameByteString primitive; provide array-mhs 0.5.8.1's IOArray/IOUArray Eq prerequisites.";
          }
          {
            file = ./patches/0011-immutable-array-equality.patch;
            reason = "Compare immutable Mhs.Array bounds and element values instead of mutable backing-allocation pointers; preserve ordinary array-mhs immutable equality while keeping mutable Eq as identity.";
          }
          {
            file = ./patches/0012-applicative-lifta.patch;
            reason = "Implement liftA through pure and the independent applicative application instead of recursively re-entering fmap; preserve containers' valid fmap=liftA State instance and terminating sequence sorting.";
          }
          {
            file = ./patches/0013-record-update-inference.patch;
            reason = "Infer an unresolved monomorphic record owner from a genuine unique selector before overloaded SetField lowering; preserve Happy's valid numeric/list attribute updates, hidden constructors, partial-field errors and typed overloaded records.";
          }
          {
            file = ./patches/0014-nested-record-builtin.patch;
            reason = "Expose the existing hasField helper through the automatically imported Mhs.Builtin module, as required by the compiler's nested-record-update lowering; preserve the unchanged nested update regression without a consumer import workaround.";
          }
          {
            file = ./patches/0015-bytestring-hgetsome.patch;
            reason = "Implement the pinned ByteString hGetSome stub with bounded reads that wait only for the first byte, EOF and size validation; preserve Parsec's actual lazy file helper and pipe behavior without filling a blocking request.";
          }
          {
            file = ./patches/0016-process-wait-status.patch;
            reason = "Decode libc system wait status through registered actual POSIX macros, preserve native Windows statuses and system errors, and share the repair with System.Cmd so hsc2hs propagates real compiler/linker/program failures.";
          }
          {
            file = ./patches/0017-storable-runtime-entries.patch;
            reason = "Register the existing C char and short peek/poke runtime wrappers already declared by Foreign.Storable and the compiler, restoring native and serialized C scalar consumers without changing their ABI assertions.";
          }
          {
            file = ./patches/0018-seekable-streams.patch;
            reason = "Provide genuine hSeek/hTell/hIsSeekable through the actual FILE/descriptor/buffer/UTF8 stream layers, preserving logical positions and typed errors for GHC interface-file backpatching without a throwing IO shim.";
          }
          {
            file = ./patches/0019-suseconds-storable.patch;
            reason = "Supply the missing Storable instance for the declared Int-backed CSUSeconds type, checking its actual GNU LP64 suseconds_t layout and native/serialized behavior while preserving old-time's timeval consumer.";
          }
          {
            file = ./patches/0020-scoped-allocation-cleanup.patch;
            reason = "Release scoped native allocations and C strings on callback exceptions through the existing masked bracket implementation, preserving Directory stat errors and their original metadata without leaking its buffers.";
          }
          {
            file = ./patches/0021-runtime-signal-callbacks.patch;
            reason = "Provide real scheduled SIGINT/SIGQUIT callbacks for GHC construction, preserving runtime defaults and using async-signal-safe native wakeups and rooted callback ownership in native and serialized execution.";
          }
          {
            file = ./patches/0022-rts-async-exception-hierarchy.patch;
            reason = "Translate the four raw RTS asynchronous exception tags through their existing Exception instance, preserving SomeAsyncException wrapping so typed AsyncException/SomeAsyncException catches and rethrows work without weakening real signal assertions.";
          }
          {
            file = ./patches/0023-checked-raw-block-io.patch;
            reason = "Preserve actual raw bytes and checked transfer/finalization errors in the existing buffer IO APIs required by GHC's pretty-printer and interface-file construction, with matching native and serialized runtime entries.";
          }
          {
            file = ./patches/0024-checked-eof-probe.patch;
            reason = "Provide GHC Binary's missing hIsEOF host interface through a checked nonconsuming stream probe, preserving unread bytes, text lookahead, codec state and typed native errors in both native and serialized execution.";
          }
          {
            file = ./patches/0025-process-temp-provider.patch;
            reason = "Share MicroHs's unchanged temporary-directory implementation privately between Directory and Process so the latter can also use the complete older GHC Directory provider without requiring an API that source era never exported.";
          }
        ];
        deps.hugs = tvp.lib.packages.withConstraint {
          category = "construction";
          reason = "The source MicroHs 0.17 bootstrap is qualified with the patched Sep2006 Hugs interpreter and its declared pattern-guard/control-stack profile, not an arbitrary future compiler generation.";
        } tvp.packages.hugs-bootstrap_2006_09;
      };
      releases."0.17.0.0" = "sha256-aTMhdcYy+5j5nx/XV/wkIaZWxPMP38LoKYa7TY3mWek=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://codeload.github.com/augustss/MicroHs/tar.gz/refs/tags/v${version}";
      discovery = {
        type = "git-tags";
        url = "https://github.com/augustss/MicroHs.git";
        prefix = "v";
        include = version: builtins.match "[0-9]+(\\.[0-9]+)+" version != null;
      };
    };
    tests = import ./tests/default.nix;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
