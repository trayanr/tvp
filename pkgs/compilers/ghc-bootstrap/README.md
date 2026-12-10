# GHC 6.2.2 hosted construction compiler

This profile builds GHC's actual batch compiler from the official 6.2.2 source
bundle with the source-built MicroHs 0.17 host. It is an intermediate construction
compiler for the source route tracked in #491, a prerequisite of ShellCheck #473.
It is not a native GHC installation with target libraries.

The complete era procedure is in `build-6.2.2.nix`. It translates Andrea Bedini's
[ghc-bootstrap GHC 6.2.2 entry stage](https://github.com/andreabedini/ghc-bootstrap/tree/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622)
to TVP's owned builder, source factories, declared providers and artifact/final
split. The reference archive is pinned by revision and SHA256. The recipe selects
ten reference patches and applies the TVP target/provider adaptations directly,
avoiding nine intermediate adaptations that those providers supersede. Provenance
retains all 19 reference hashes, the actual selected order and the reasons for
each superseded patch. The upstream Nix expressions are not evaluated, and this
recipe introduces no Nixpkgs input. [Attribution and licensing](../../../bootstrap/haskell/README.md)
are retained in the tree and installed output.

The recipe stages the reference's 31 static `.hs-boot` interfaces and 11
Haskell98 source facades. Small source patches preserve the real `ModuleName`
type and select TVP's complete IO, time and process providers. These files
replace the Python boot-interface generator and compiler-import rewriter.
Host header aliases are explicit source patches. GHC's original C-built
`unlit` extracts literate Haskell, followed by the declared preprocessors and
generators. Python retains source inventories, build orchestration, measured
target configuration and installation; it no longer constructs type interfaces
or rewrites compiler imports.

TVP retains real source-owned byte arrays, string/pointer operations, binary
serialization, filesystem and time providers, signals and exception handling.
The reference's temporary placeholder interfaces do not replace them. The host
runtime selects wrapping machine-Int arithmetic, as the historical compiler
requires; the installed SDK compiler uses the same runtime configuration.

The build retains the original source and licenses, removes shipped generated
compiler outputs, regenerates the three Happy parsers and Alex lexer, and derives
primitive-operation tables from the original declarations. Native target facts
come from the original configure probes and independent native C observations.
DerivedConstants and NativeDefs come from the original C generators. The compiler
uses genuine `__MHS__` branches; it never claims that MicroHs is a GHC release.

| Interface or feature | Hosted construction profile |
| --- | --- |
| Batch Haskell frontend, optimizer and via-C backend | Actual GHC compiler modules |
| Binary interface reader/writer and package configuration parser | Enabled, with boxed host representations and compatible integer limb encoding |
| External Core parser and foreign-call source handling | Retained |
| Strings, byte buffers, uniques and bit sets | Explicit MicroHs branches; native branches retained |
| Process execution | Original `rawSystem.c` argument vectors and wait-status handling |
| SIGINT/SIGQUIT and compiler exceptions | Real MicroHs signal callbacks and typed exceptions |
| GHC host RTS `-H` / `-Rghc-timing` | Rejected with an explicit unsupported-profile diagnostic |
| Compiler host SCC cost-centre profiling | Unsupported by MicroHs0.17; labels and expressions retained as equivalent SCC pragmas for native GHC |
| Host integer arithmetic | Wrapping machine Int; signed-width binary reads preserve high bits |
| Unregistered target C generation | Selected construction profile |
| x86_64 native code generator | Excluded by upstream 6.2.2 architecture support |
| GHCi and Template Haskell | Excluded from this host profile, following the original non-interpreter source selection |
| Native target RTS | Separate vanilla construction archive in `ghc-rts-bootstrap_6_2_2`; other profiles remain outstanding |
| Target base/Haskell98 and compiler fixed point | Outstanding on #491 |
| Later GHC releases, Cabal and ShellCheck dependencies | Outstanding on #491 / #473 |

`bin/ghc-bootstrap` runs the hosted compiler with its installed support directory.
Its default package database stays empty. Frontend construction checks explicitly
select the target topdir from `ghc-core-interfaces-bootstrap_6_2_2`: even with
`-fno-implicit-prelude`, GHC needs its genuine core interface declarations.
This does not register a complete target base library or native compiler.
`bin/mhs-ghc-bootstrap` compiles consumers of the installed compiler modules with
the declared array, containers, Directory, old-time and MicroHs source providers.

Three focused automatic checks cover actual C/interface production and rejection
of an ill-typed program, compiler core bytes/Unicode/bounds/mutation plus safe
external-tool arguments, and binary serialization with an independent wire-format
check. Buildbot owns all compilation and execution. Local checks are source-only
or evaluation-only; they do not establish that the construction compiler works.

Compilation and installation precede the artifact split; output relocation,
stripping and lookup-path auditing follow it. Installed tests depend on the final
output. Test-only edits do not rebuild production.

The next construction procedures remain separate work: complete target
base/Haskell98, the first native compiler, and native rebuilding/fixed-point
qualification before ordinary installed GHC and later release eras. The separate
vanilla RTS archive does not complete that chain. Each procedure selects its actual earlier
compiler, generator and library providers; a later version uses a complete
versioned builder when its procedure changes.

The family declares release discovery at the official GHC download index,
including stable source-bundle versions across release lines. Discovery does not
imply that newer source eras use this construction procedure. The 6.2.2 archive
SHA256 is `a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
The official source listing and release feed were verified on 2026-12-10.
