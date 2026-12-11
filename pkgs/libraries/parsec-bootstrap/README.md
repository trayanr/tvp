# Construction Parsec source provider

This family retains Parsec **2.1.0.1**, the complete upstream parser interface
used by GHC 6.2.2's `genprimopcode` construction tool. It supports the source GHC
ladder on #491 and ShellCheck on #473. The unused MicroHs Parsec 3 construction
profile has been removed; broader native GHC/Cabal library packaging remains
separate work on #518.

The official archive is
`https://hackage.haskell.org/package/parsec-2.1.0.1/parsec-2.1.0.1.tar.gz`,
15,430 bytes, SHA256
`2d85e5b5c8b2b1f341037ce67e1db7fa47b31c083136796cfef9e5b945c656df`.
The archive matches independent all-cabal-hashes metadata and its Cabal version.
Its preserved LICENSE contains the two-clause BSD text, despite the old Cabal
file's BSD3 label; package metadata follows the actual license.

All ten authored public modules are installed. They retain the original
consumed/empty replies, committed choice, explicit `try`, lookahead, labels,
source positions, parser state, token/language records, expression operators and
permutation parsing. The nhc98-only exclusion of Token/Language does not apply
to the selected MicroHs provider. There are no optional production flags or
executables in this release.

The compatibility patch supplies modern Applicative and Alternative through
existing parsecReturn/ap and parsecZero/parsecPlus, and moves the original
parsecFail method into MonadFail. Source preparation spaces the single
`not.null` composition for MicroHs's record-dot parser. No parser machinery or
committed-choice semantics are replaced.

The installed source-path manifest names the actual source-built MicroHs 0.17
base provider. These are Haskell source interfaces, not native GHC ABI or Cabal
registration. The recipe preserves complete original sources, upstream metadata
and notices, applies compatibility changes and installs before the artifact
split. Finalization copies and checks the artifact. Compilation and execution
belong to automatic CI.

Three focused installed checks preserve the selected provider's parser/error/
state assertions, original genprimopcode-shaped parsing, and complete toolkit
interfaces. They compile against explicit installed source roots without ambient
package lookup. Native GHC registration, additional compiler profiles and
rendered documentation remain separate from this construction provider.
