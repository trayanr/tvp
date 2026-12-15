# QuickCheck 2.6 native GHC library

This source provider unlocks Alex3.1.3's authored scanner for GHC7.8.4, under
prerequisite #593 and the complete Haskell/ShellCheck route #473/#491. It uses
the original `Setup.lhs` and GHC7.4.2's bundled Cabal1.14.0, base4.5.1.0,
random1.0.1.1 and template-haskell2.7.0.0. GHC7.4.2 is qualified by CI495;
QuickCheck's new outputs still require their own automatic CI.

The official Hackage archive is
`https://hackage.haskell.org/package/QuickCheck-2.6/QuickCheck-2.6.tar.gz`,
also served by Hackage's `hackage-content.haskell.org` archive endpoint.
It is 26,466 bytes, SHA256
`8001c00a1892714d914e5007ba72cdd428c1ea4c6b8418c6cb5e7809753d970d`.
The independent all-cabal-hashes QuickCheck/2.6 metadata agrees. The archive's
Cabal version is 2.6; its stale `source-repository this` tag says2.5.1.1 and
is not used to identify or fetch this release.

All three authored flags are explicit. `base4` selects the actual compiler's
ABI, while `base3` and the pre-base3 branch are mutually exclusive alternatives
whose libraries this compiler does not supply. `templateHaskell` is enabled.
All twelve exposed modules, including `Test.QuickCheck.Function`,
`Test.QuickCheck.Monadic` and `Test.QuickCheck.All`, plus the hidden exception
module are compiled. Vanilla, profiling and shared libraries/interfaces, the
GHCi object, Haddock HTML/interface files and Hoogle text are installed.
Hyperlinked source needs native HsColour (#582); ordinary documentation stays
enabled. There are no package executables or declared upstream test components.

Construction and runtime providers are explicit. The selected registered
GHC7.4.2/GMP6.1.2 ABI is the provider needed by Alex; a different compiler or
Integer ABI requires rebuilding this library against that provider, rather than
reusing its registration. Cabal1.14/GHC7.4's original build procedure has no
parallel module-build option; no fixed worker or core limit is added.
The legacy base3 and pre-base3 construction profiles remain outstanding on
#593. This prerequisite covers the base4 profile required by Alex and does not
close QuickCheck's broader source-profile work.

Compiled libraries and Cabal-generated registration text live in the artifact.
Finalization relocates the artifact prefix, repairs shared-library provider
paths and creates the output's own package cache. The construction compiler's
global database is never modified. The installed database is
`lib/ghc-7.4.2/package.conf.d`; GHC7.4 consumers use its actual
`-package-conf DB -package QuickCheck` interface, not the later `-package-db`
spelling. Cabal's `--package-db=DB` option translates to that compiler interface.

Three bounded installed checks inspect all interfaces/ways and docs, execute
deterministic properties/generators and real shrinking through vanilla,
profiling and shared consumers, and compile/run Template Haskell property
discovery. These are small installed consumers, not a full upstream suite.
