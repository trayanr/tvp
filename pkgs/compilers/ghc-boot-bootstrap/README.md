# Native GHC 6.2.2 boot interface

This construction family presents the qualified native stage3 compiler with
its original native `ghc-pkg` and complete bundled Parsec library. These are
the next prerequisites for GHC6.2.2's original configure/build/install procedure.
The catalogue version is the verified GHC source-bundle version; this bundle
does not declare an independent Parsec release version.

The complete builder adapts Andrea Bedini's pinned
[boot procedure](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/boot.nix).
Reference revision `5ae701d7bc208637aee225dfd11d606718cf218c` has archive SHA256
`1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa`.
The official GHC6.2.2 source archive has SHA256
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
[Author attribution and licensing](../../../bootstrap/haskell/README.md) remain
in the repository and installed output. The original GHC license, Parsec's
Daan Leijen license and the reference's BSD-3-Clause license are retained
separately. No Nixpkgs recipe is imported.

The original four-module package manager is compiled by native GHC. Its authored
`ParsePkgConfLite.y` is regenerated with declared Happy1.19.5 and the pinned
GHC6.2.2 target-syntax adaptation; `Version.hs` follows the original Makefile's
two-line generation using the verified ProjectVersion. All ten authored Parsec
modules are compiled, including its token, expression, language and permutation
interfaces, then archived with their genuine native interfaces.

Unlike the compiler grammars, the package grammar has no explicit `%monad`.
Happy1.19.5 therefore emits an identity monad with a later `Applicative`
instance. A checked, target-specific patch removes only that three-line
instance: GHC6.2.2 predates this class, and the generated original `Monad`
instance already defines the required return and bind. The authored grammar,
parser tables, identity type and Functor/Monad behavior are preserved. Happy's
general templates remain suitable for their other targets.

The compiler's existing package metadata supplies the qualified GNU89, wrapping,
non-PIE, NO_REGS/mini-interpreter and native link options. The wrapper supplies
the same narrow GCC16 warning-compatibility flags used by the earlier native
C procedure. Native `--make` performs its original dependency ordering; this
source era has no parallel `--make` interface. No custom compiler scheduler,
manual replacement linker or additional Haskell implementation is maintained.

The side database registers only the real bundled Parsec package, with explicit
native library/import directories and a dependency on the actual base provider.
It is selected explicitly through `-package parsec`. Unlike the reference's
broader compatibility database, it advertises no empty `unix`, `lang`, `util`,
`text` or `data` packages. Their legacy build flags are guarded below GHC5.04,
and the compiler's native Unix package requirement is under its GHCi branch;
the actual boot compiler's canonical version is602 and that loader is unsupported for this source
era's x86_64 target. Later procedures must provide real APIs when required.

`ghc` delegates to the qualified native compiler and adds this Parsec database.
`ghc-pkg` reads both the provider's real package database and this side database.
User-supplied final `-f` options select a writable database for updates, as the
original package manager specifies. The installed default database remains
immutable. The package manager's supported `-g` object-generation option uses
the declared Binutils linker; its output can be generated even though loading
GHCi is unsupported on this target.

| Interface | Construction scope |
| --- | --- |
| Native compiler and automatic C/link driver | Qualified stage3 compiler with matching base/Haskell98/RTS/GMP and explicit side database |
| Package metadata and management | Original list/show/add/update/remove/field/definition interfaces |
| Automatic GHCi object generation | Original `ld -r` mode with declared Binutils; no GHCi-loader claim |
| Parsec | All ten original native modules, archive, interfaces and actual package record |
| GHCi/TemplateHaskell and NCG | Existing verified GHC6.2.2 x86_64 source restrictions remain |
| Original configure installation, additional ways/tools and later compiler eras | Outstanding on #491 and #473 |

Compilation and installation produce an artifact. Its side database is relocated
to the final prefix after the split; executable wrappers, RPATH repair and audits
then use the finalization workspace. The three installed checks cover exact
versions/package/interface inventory, isolated database mutations including a
real relocatable GHCi object, and an automatically compiled/linked native Parsec
consumer with token/expression/permutation/error-position behavior. Their locale
and timezone are explicit and their fixtures contain neutral ASCII text.
