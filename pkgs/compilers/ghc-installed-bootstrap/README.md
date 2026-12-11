# Original installed GHC 6.2.2

This construction family runs the original configure, Make boot, compiler stages
and installation rules with the qualified native boot compiler. It installs its
own compiler, runtime, libraries, package manager, HSC generator and original
utilities. The predecessor compiler is a build input, not a runtime delegate.

The complete era builder adapts Andrea Bedini's pinned
[installation recipe](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/inst.nix).
Reference revision `5ae701d7bc208637aee225dfd11d606718cf218c`, archive SHA256
`1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa`,
is retained with [author attribution and licensing](../../../bootstrap/haskell/README.md).
The official source-bundle SHA256 is
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
No Nixpkgs recipe is imported. Source, reference, configured and freshly generated
input inventories and the complete production logs are installed for review.

All six authored Happy grammars and the Alex lexer are regenerated. The pinned
target adaptation and checked default-identity patch retain GHC6.2.2's grammar
semantics; shipped generated Haskell/interfaces/objects are not compiler seeds.
Preferred, hand-authored RTS `.hc` sources are preserved. The original build
system generates primitive metadata, apply code, configuration and C ABI headers.
The reference's measured HTYPE probe uses the declared C compiler. Its three RTS
compatibility patches and GMP6.1.2 preserve the qualified allocator/Integer ABI.
The original System.system C provider is bound to the declared Bash path before
compilation; glibc's real execvpe replaces the conflicting bundled declaration
and definition. The original Unix Cbits file's timer-reset helper is retained
verbatim: executeFile needs it before replacing the process image.
The original terminal probe uses the declared provider's actual library name
(`ncursesw`), including its cache key and Readline link metadata. Configure
validation checks the exported `GhcLibsWithReadline`, real link libraries and
versioned header/API macros. The custom linker probe uses an ANSI C function
definition so GCC16 tests the linker instead of rejecting implicit int. Both
authored configure inputs and the release script retain these adaptations.
The profiling counter definition keeps the external linkage declared by its RTS
header.
The eager-blackholing CAF info table names its actual `stg_` entry function,
repairing the original ticky-mode link typo without changing blackhole behavior.
Explicit Make prerequisites cover the old dependency scanner's omissions:
eleven base modules implicitly import Prelude, and generated primitive wrappers
need GHC.Base's wired-in definitions. Fractional defaulting loads GHC.Float while
compiling Text.Read.Lex, so its interface is another explicit prerequisite.
The six Data.Generics modules have explicit Prelude imports only under Haddock;
their normal compilation needs the implicit Prelude prerequisites too.
Each edge follows the selected library way;
parallel compilation and the original source implementations are retained.

| Interface | Scope |
| --- | --- |
| Compiler | Optimizing unregisterised via-C compiler, original stage2 installed layout |
| Core packages | base, haskell98, haskell-src, network, parsec, QuickCheck, Unix and Readline |
| Legacy packages | Real lang/concurrent/posix/util/data/text/net/hssource implementations |
| Library ways | Vanilla, profiling and ticky; distinct coinstalled archives/interfaces |
| RTS ways | Matching library ways plus threaded, threaded profiling and supported debug combinations |
| Installed utilities | Original ghc-pkg, hsc2hs, unlit, hasktags, hp2ps and source-selected utilities |
| NCG, GHCi, Template Haskell | Verified GHC6.2.2 x86_64 target restrictions remain; no unavailable loader is advertised |
| SMP/PVM | SMP unsupported for this unregisterised/x86_64 source target; PVM requires a separate missing provider |
| GranSim | GHC6.2.2's original GRAN scheduler/collector/linker interfaces conflict; source repair remains outstanding on #491 |
| Graphics, ObjectIO and Haddock | Outstanding dependency/source compatibility work on #491; this construction family does not claim their interfaces |

Stage1 must precede stage2; the upstream all target leaves them independent, so
the builder sequences those stage boundaries while GNU Make uses NIX_BUILD_CORES
within each. The vanilla, profiling and ticky passes establish every selected
core and legacy package in the original database. Checked Make logs reject
nested errors even if a legacy recursive loop
returns success. The supported runtime ways can coexist in one installation;
programs choose their intended mode through the original driver flags.

CI429 reached the extra GranSim (`mg`) pass after those libraries compiled.
In the exact official 6.2.2 source, `GRAN` removes `sleeping_queue` while
Schedule.c and Select.c still use it. Schedule.c passes a collector callback to
`markSparkQueue(void)`; its GranSim implementation still calls the removed
`MarkRoot` interface. Linker.c also puts the address of the processor-indexed
`run_queue_hd` macro in a constant initializer. These source conflicts block
GranSim for this release. Enabling it requires a port of its scheduler,
collector and linker interfaces followed by an installed simulator check;
the feature remains actionable on #491. The exclusion is scoped to GHC6.2.2
GranSim, independently of other releases' support.

Compilation and original installation precede the artifact split. Finalization
copies the artifact, relocates the actual text drivers/database, supplies declared
runtime tools, repairs RPATHs and audits the result. It never recompiles source or
rewrites arbitrary binary strings. Three automatic installed checks cover the
actual version/package/way interfaces, optimized programs using bundled parser,
Unix, networking, Readline and deterministic QuickCheck behavior across supported
modes plus the GMP/GC regression, and an actual installed hsc2hs generation and
native consumer. The bundled reader parses a floating exponent and Data.Generics
inspects a real constructor in every mode.
Profiling modes inspect actual cost-centre reports; ticky mode requests and
inspects its allocation/entry statistics. The new base's actual System.system shell path, POSIX argv0
and nonzero exit status are checked in every consumer mode with an empty child
search path. A real fork/execute/wait cycle exercises the Unix timer helper and
glibc execvpe with an explicit child environment in every mode.
Package-path checks inspect the original `$libdir/imports` metadata and the
resolved final Prelude interface separately, matching the compiler's relocation
contract. The Unix archive must export its timer-reset helper.
Locale/timezone are explicit, with neutral ASCII fixtures.
