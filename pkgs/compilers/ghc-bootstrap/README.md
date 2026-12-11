# GHC 6.2.2 entry compiler

This is the MicroHs-hosted construction stage from Andrea Bedini's
[ghc-bootstrap](https://github.com/andreabedini/ghc-bootstrap/tree/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622).
It builds the official GHC 6.2.2 sources so that the later, separate native
RTS, base and compiler stages can be compiled without an external binary GHC.
It is a deliberately limited bootstrap profile, not a general installed GHC.

`build-6.2.2.nix` ports the reference's `nix/tree.nix` and `nix/stage1.nix`
procedures to TVP's source factories, declared tools and artifact/final split.
All 19 pinned compiler patches and the complete upstream compatibility trees
are consumed from the verified reference archive. No reference Nix expression
or Nixpkgs package set is imported. Attribution and the retained BSD license
are in [bootstrap/haskell](../../../bootstrap/haskell/README.md) and installed
with the compiler.

The upstream `hsboot`, `shims`, `common/shims`, `shims-ghc` and `shims-h98`
directories precede the compiler modules on the MicroHs import path. They
provide the entry-stage string, array, time and other compatibility interfaces.
A narrow IO export patch removes the reference's duplicate EOF/seek/file-size helpers
where the declared MicroHs provider already supplies those operations. Both
legacy `IO` and `System.IO` then export the same underlying entities.
There is no separate old-time, old-locale or GHC Directory SDK, nor an entry
dependency on TVP's array/containers SDKs. Native GHC's later libraries are
compiled from the original bundled sources rather than from these shims.

The original configure probes and independent native observations supply
target facts. Shipped compiler parsers and lexers are removed before the
authored grammars regenerate through declared Happy/Alex providers; primitive
tables likewise regenerate. This intentionally retains stronger source
regeneration than the reference's converted shipped lexer. The authored
`Lexer.x` receives the same modern `P` class instances and array-lookup
adaptation as the reference conversion script, before Alex runs. The parser
state, sequencing and failure primitives remain unchanged; native branches
retain the original class hierarchy. GHC's original
`unlit` handles literate sources. MicroHs generates the actual native FFI,
linked with the reference's small C support file. Wrapping host Int arithmetic
matches the historical compiler's assumption.

| Capability | Construction profile |
| --- | --- |
| Batch frontend, optimizer, via-C and interface files | Enabled for the bootstrap chain |
| Filesystem modification times / `--make` | Reference shim reports unsupported; no general recompilation API is claimed |
| EOF, handle seeking and file sizing through Haskell98 IO | Reexported from the declared MicroHs provider |
| GHC RTS `-H` / `-Rghc-timing` | Explicitly rejected, rather than silently ignored |
| x86_64 native code generator, GHCi, Template Haskell | Outside this first-stage profile |
| Full target libraries and native compiler behavior | Owned by the later base/native/installed stages |

The reference's `__GLASGOW_HASKELL__=408` preprocessing selector chooses its
historical library compatibility branches. It does not identify the host
executable as GHC: MicroHs remains the declared source-built host and the
produced compiler reports GHC 6.2.2.

MicroHs handles flush normally on close, so its branch excludes the obsolete
GHC hPutBuf workaround that appends a NUL byte. The independent binary checks
retain exact signed-width, Integer and FastString-dictionary byte comparisons.
Construction archives use GNU ar's deterministic mode. Installed configuration
provenance retains measured target facts and hashes of the generated headers and
Config.hs, without hashing the diagnostic configure log's hostname/kernel data.

`bin/ghc-bootstrap` runs the entry compiler; its package database is initially
empty. Frontend tests select genuine target core interfaces explicitly.
`bin/mhs-ghc-bootstrap` compiles small consumers of the installed upstream
compatibility sources with the same host runtime configuration.

Three focused automatic checks cover C/interface exchange and compiler error
handling, interface binary encoding, and the installed pinned reference sources.
The full native compiler and installed-library checks remain on their separate
stages. Compilation and execution belong to normal automatic CI; local source
audits and no-build evaluation are not runtime qualification.

Official GHC source SHA256:
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
The family retains stable official release discovery. Its single admitted
source era is 6.2.2; later compiler releases use their own complete procedures.
