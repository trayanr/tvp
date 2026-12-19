# GHC RTS apply generator

This family builds the complete authored GHC6.2.2 `GenApply.hs` with actual
source-built MicroHs0.17, cpphs1.20.9 and Pretty1.1.3.6. Catalogue version6.2.2
identifies the verified GHC source bundle. The utility has no independent
version declaration, options or stdin protocol: its original main emits the
complete RTS apply code and ignores arguments and stdin.

The official source archive is
https://downloads.haskell.org/~ghc/6.2.2/ghc-6.2.2-src.tar.bz2,
5,406,427bytes, SHA256
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
Keep both authored files (`GenApply.hs` and `Makefile`), the actual GHC VERSION
and BSD3 license, complete compiler module/generated C, matching target
configuration and untouched MachRegs/StgFun/Apply headers in the output.

## Profiles and target configuration

The canonical `genapply_6_2_2` uses the real registered x86_64 target mapping.
Select `variants.unregistered.genapply_6_2_2` for the upstream `NO_REGS` build.
Both profiles share one complete procedure and each has its own installed
checks. The profile choice is an explicit required builder argument, supplied
through the family table and variant opts.

Compile and run the small target probe with the selected TVP C compiler during
ordinary package CI. It verifies native Linux/x86_64/LP64, observes the actual
`sizeof(double)` and `sizeof(void *)`, and includes the original `MachRegs.h`
with the selected profile. Its config records prefixed observed register
limits for inventory; it never replaces the header's real MAX_REAL macros.
The same `NO_REGS` selection is passed to the actual source preprocessor.
Preprocess the authored module at its original path so its relative target
header includes retain their meaning. Cpphs's `--strip` removes C89 comments
from the real included headers before the result is parsed as Haskell.

GHC6.2.2 explicitly maps registered x86_64 to maximum vanilla register1 and
float/double/long maxima0. The unregistered header path derives all maxima0.
GenApply explicitly excludes R1 from argument registers, so neither x86_64
profile has argument registers. Their configured metadata must remain distinct,
while their emitted apply code should coincide. Preserve both profiles rather
than silently replacing the supported registered configuration with NO_REGS.
Other architectures need their actual source mapping, compiler and platform
qualification.

## Complete upstream interfaces

| Interface | Enabled scope |
| --- | --- |
| Argument kinds | N/P/V/F/D/L and actual target word sizes |
| Apply code | All14 authored argument patterns, stack/heap checks, function/PAP/BCO/thunk dispatch, saturation and remaining arguments |
| Stack application/save | All22 authored patterns, matching apply/save functions, register/stack locations and return/GC frames |
| Indexed tables | Complete stg_ap_stack_entries, stg_stack_save_entries and stg_arg_bitmaps with original ARG indices and target-sized bitmaps |
| Pretty interface | Real Text.PrettyPrint document composition/rendering, not a local replacement |
| Native behavior | Complete stdout generation; original ignored-argument/stdin behavior |

There are no additional generator modes, Cabal flags or optional libraries in
this source era. The only patch selects modern hierarchical imports and hides
Prelude's unrelated `(<>)` so the actual Pretty operator remains unambiguous.
Every generator body is byte-identical to the official source.

The native compiler stage uses actual MicroHs `-z` output and the selected
GCC/MicroHs runtime. A fresh run of that new generator creates the installed
`share/genapply/generated/AutoApply.hc` reference for this exact configuration.
No archived generated RTS code or additional binary compiler seed is used.
The installed compiler source retains explicit Pretty/MicroHs module-provider
roots for reconstruction. Compilation, fresh generation and installation
precede the artifact split; only copying, stripping and path repairs follow it.

## Qualification and consumer follow-through

Three focused checks per public profile cover native generation, complete
tables/bitmaps and actual selected configuration. The configuration consumer
uses the original MachRegs and StgFun headers with the real config and selected
compiler; it does not fabricate a mock RTS to compile the generated code.
Full integration of emitted code needs GHC's actual configured RTS and belongs
to #491. That consumer must invoke the declared source-built generator with
its proper profile; the installed reference is qualification data, not a
substitute for rebuilding the consumer's generated source.

This prerequisite is #526 under the original #473 claim. After validation, GHC
#491 must use it with the landed hsc2hs, Alex, Parsec and genprimopcode providers
and continue the genuine compiler/library/runtime source ladder. ShellCheck's
source production and separately selectable development profiles must adopt
the completed GHC provider as it lands.
