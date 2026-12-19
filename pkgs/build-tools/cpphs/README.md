# Source-built cpphs and its module interface

cpphs1.20.9 is the next source tool for GHC #491 and the ShellCheck
source/development migration #473. The existing claim stays with #473;
[cpphs #499](https://github.com/trayanr/tvp/issues/499) tracks native/library
coverage and remaining GHC/Cabal integration.

Official source: https://hackage.haskell.org/package/cpphs-1.20.9/cpphs-1.20.9.tar.gz
(45,001 bytes), SHA256
`978df2ae7143f2ddf9b1354370373ed104357845401b50001dca1c1cd30c0b1f`.
Independent downloads agree; both Cabal and Main metadata identify1.20.9.
The archive contains Haskell sources and package/docs/notices, without a
compiler binary or generated compiler C payload.

## Construction and source interface

Declare the source-built MicroHs0.17 compiler and complete preprocessed
Polyparse1.12 profile. Do not copy/rebuild an independent Polyparse input or
consume MicroHs's shipped generated cpphs payload. Its Hugs-derived source
compiler emits fresh cpphs1 C; the owned GCC builds that first native tool.
Use it as the explicit MHSCPPHS provider while MicroHs emits generation2 C,
then compile/install that native cpphs. Both C links use the normal owned
GCC driver and hardening; the reference's blanket hardening disable and
warning suppression are not adopted. Compression uses MicroHs's native
supported runtime. No downloaded Haskell compiler seed is introduced.

The compatibility patch reproduces the Haskell postimage of
[ghc-bootstrap cc45d7960ac167c257deebf15124c68beebd398e](https://github.com/andreabedini/ghc-bootstrap/tree/cc45d7960ac167c257deebf15124c68beebd398e/cpphs),
whose changes originate in malcolm-wallace-universe commit
3ec065411afb499f4c73d74be0e70e2454d0ed29. It makes composition explicit for
MicroHs record-dot parsing and selects its private TimeCompat locale interface.
Zero-context patching retains removed upstream whitespace for exact zero-fuzz
application; added code and other changed files are clean.

Install all11 Language source modules under `lib/cpphs/src`, including both
public APIs Language.Preprocessor.Cpphs and Language.Preprocessor.Unlit and all
private implementation modules (HashDefine is mandatory, not an optional
Cabal feature). The qualified consumer chooses this module directory, the
declared Polyparse module directory, MicroHs's cpphscompat and lib directories.
This native/source profile does not install GHC .hi/archive interfaces or a
Cabal registration. Those remain open on #499 pending source GHC/Cabal #491.
No incompatible ABI/build option is hidden by the construction compiler choice.
The installed `share/doc/cpphs/modules.list` inventories all11 modules and
`share/doc/cpphs/TVP.md` describes this profile. A consumer uses:

```sh
mhs -a -i -i. -i<cpphs>/lib/cpphs/src -i<microhs>/cpphscompat -i<polyparse>/lib/polyparse-bootstrap/src -i<microhs>/lib Main -oconsumer
```

The prefixes identify the explicitly selected TVP providers, not ambient
Cabal/package databases.

## Feature inventory

The source era declares no Cabal flags or optional dependencies: base, time,
directory and Polyparse support both executable and library. All compatible
native features remain available in the default binary. Haskell/text lexing,
traditional/ANSI macro rules and literate modes are selected at runtime.
The eleven boolean switches are --nomacro, --noline, --linepragma, --pragma,
--text, --strip, --strip-eol, --hashes, --layout, --unlit and --nowarn.
Define/include/output/preinclude options, help/version and --cpp compatibility
conversion remain upstream interfaces. Preserve upstream defaults and quirks:
-U is accepted but ignored, directives require column one, missing includes
warn and continue, and --cpp has its historical argument-conversion behavior.
No optional integration is removed to reduce construction or CI work.

MicroHs's private cpphscompat time provider originally ignored format strings
and returned epoch seconds, with an undefined locale. The directly required
provider repair implements the English UTC %d/%b/%Y/%H/%M/%S fields needed by
__DATE__/__TIME__, preserves literals/%% and both locale interfaces, and rejects
unsupported directives. It is explicitly not the public Haskell time-package
ABI. Its existing native clock uses POSIX gettimeofday; date/time formatting
stays UTC as in cpphs's original time-package calls. All built-in macros remain
functional rather than inheriting the reference stub.

## Validation and installed state

All preparation, compilation and installation finish before the artifact split.
Finalization copies the artifact and repairs ELF outputs. Installed sources and
generation2 C remain available for independent source/preprocessing checks.
Three focused automatic checks cover native macros/includes/conditionals,
Haskell/literate/location/options/errors/UTF8/real date/time; an installed
library consumer through both public modules, two passes, symbol table, tokens,
positions, direct HashDefine parsing/expansion and Unicode/time; and generation3 C through installed cpphs compared
with generation2. The last check emits C only and does not compile another
native program. Existing MicroHs language/native/fixedpoint checks remain;
its language smoke adds deterministic epoch/pre1970/leap/century UTC vectors.
The native check also verifies ELF RELRO, immediate binding and a nonexecutable
stack from the selected compiler contract. Local work is source preparation and evaluation only. Automatic catalogue CI
owns compilation and installed execution; no extra upstream suite is selected.

Preserve README, CHANGELOG, HTML documentation, the shipped man page, all three
LICENCE files and complete modified source. Select shipped GPL2 terms for the
executable and LGPL2.1 for library source; the archive omits the linked COPYRIGHT
exception text, so no additional exception terms are invented. The commercial
alternative is not selected for modified/source distribution. Keep the pinned
reference's BSD3 attribution separately from upstream notices.
