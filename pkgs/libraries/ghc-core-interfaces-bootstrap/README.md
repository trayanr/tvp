# GHC 6.2.2 target core-interface construction

This deliberately limited source-bootstrap profile compiles the complete
`libraries/base/GHC/Base.lhs` from the official GHC 6.2.2 archive into its actual
`.hi` interface and emitted `.hc` C source. The compiler is the declared
source-built MicroHs-hosted GHC 6.2.2 provider. The original, explicitly
handwritten `GHC/Err.hi-boot` closes the bootstrap source dependency; no substitute
GHC.Base declarations or binary Haskell compiler seed are supplied.

GHC 6.2.2's renamer loads its ubiquitous GHC.Base string operations even when
implicit Prelude imports are disabled. Supplying the genuine core interface
allows primitive-only construction consumers to use that unchanged compiler
behavior. GHC.Base itself can be compiled first because its own declarations are
local; its only imports are wired-in GHC.Prim and the source GHC.Err boot file.

The public `sourceLayout.topDirectory` contains the target package database,
configured headers from the declared compiler, original source, source boot
interface, generated GHC.Base interface and C output. Pass it as the final
`-B` argument to `ghc-bootstrap`; the original driver selects the last such
argument. The database registers only interface paths and declares no native
libraries or RTS linkage. The tools/usage files remain linked to the declared
compiler provider.

This is the first target-base construction boundary. It does not provide the
native RTS, native object archives, all 147 base modules, a native GHC or a
general executable-linking environment. Those stages remain outstanding on
#491, followed by the Cabal/library path needed by ShellCheck #473. The
[pinned reference procedure](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/base.nix)
builds the whole base library from this starting point; attribution is recorded
in [bootstrap/haskell](../../../bootstrap/haskell/README.md).

Two focused installed checks read the actual interface declarations and compile
a primitive consumer through this target configuration. Buildbot owns all
compilation and execution. Local checks are source-only or evaluation-only.
The compile/install artifact precedes final output finalization. Installed tests
depend on the final output.

The family retains release discovery at the official GHC source index; discovery
does not qualify additional compiler eras for this construction procedure.
