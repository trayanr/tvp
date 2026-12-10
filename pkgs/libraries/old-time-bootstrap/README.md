# Complete old-time compiler-construction profiles

This family covers all 14 published old-time releases, 1.0.0.0, 1.0.0.2–7,
1.1.0.0–5 and 1.1.1.0. Hackage did not publish 1.0.0.1. All archive versions and
SHA256 hashes match independent official hackage-content downloads. Retain the
exact original sources, archived Cabal metadata, license and supplied changelogs
alongside the prepared modules.

This is the genuine System.Time provider needed by GHC6.2.2's compiler timestamp
and recompilation interfaces (#491), under the existing ShellCheck source and
development claim (#473). The complete old-locale dependency is validated by
PR540/master catalogue368. Broader old-time profile work remains on
[#541](https://github.com/trayanr/tvp/issues/541).

## Installed profiles and interfaces

| Profile | Provider and procedure | Clock conversion scope |
| --- | --- | --- |
| Canonical native MicroHs | Fresh Configure/header facts, actual hsc2hs, authored C wrappers/static library, native Main.makeFFI generation | Qualified signed LP64 time_t/CTime and native calendar range |
| Public hugs variant | Actual Hugs.Time primitives, complete Haskell source selected with __HUGS__ | Signed Int32 seconds, -2147483648 through 2147483647 |

Choose the canonical old-time-bootstrap version or the corresponding
variants.hugs version. The two compiler/primitive ABIs have complete independent
builders, while one literal release/hash table and source factory cover both.
All 14 releases are available in each compatible profile; no release is removed
to reduce build volume.

Native consumers use bin/mhs-old-time. It selects the complete installed
System.Time, declared old-locale and MicroHs Prelude providers, actual generated
native FFI, installed headers and authored C support library. Hugs consumers use
bin/runhugs-old-time with its actual interpreter/primitive provider and matching
Prelude class identities. Public source roots and dependencies are recorded in
share/old-time-bootstrap/source-paths.

MicroHs's -z flag selects compressed combinator data; it is not an FFI selector.
Native compilation generates the real FFI from the authored declarations. The
standalone generic combinator evaluator cannot acquire arbitrary new native FFI
symbols merely by reading a .comb file. Package/runtime distribution of those
external FFIs remains actionable MicroHs profile work on #495. Native GHC/Cabal
library registration also remains outstanding until #491 supplies that ABI.

## Full API and upstream constraints

Every release installs the complete public System.Time module: ClockTime,
CalendarTime, TimeDiff, Month, Day, current clock, local/UTC/calendar conversion,
clock arithmetic/differences/normalization and calendar/time-difference locale
formatting. Preserve all 12 CalendarTime fields and all 7 TimeDiff fields.
ClockTime supports Eq/Ord/Show; Month/Day and the other records retain their
declared classes. ClockTime has no upstream Read instance.

Upstream declares no optional production flag or external integration beyond
base, old-locale and the native libc/primitive time provider. The latest release
adds an optional Tasty upstream suite; it is not a production dependency or part
of default qualification.

Verified upstream limits apply to all 14 source releases: numeric %z formatting
is unfinished, %-/%_ padding modifiers are ignored, and normalizeTimeDiff uses
approximate 30-day months/365-day years with picosecond normalization unfinished.
Retain the public functions and record these exact upstream scopes. The package
does not claim complete strftime or exact calendar-duration normalization.

## Native correctness and source boundaries

All releases share the authored System/Time.hsc, cbits/timeUtils.c,
include/HsTime.h and Configure layout. Early direct libc imports change to
hscore wrappers from 1.0.0.3; later capi declarations are source-level admission
differences within the same native procedure. Use __MHS__ at the genuine native
header/C boundaries. Preserve the genuine GHC and Hugs branches. No compiler
version or Cabal base identity is fabricated.

Remove shipped HsTimeConfig.h and stale configuration products from early
archives before generating current facts. Actual Configure and hsc2hs read the
selected native headers. Verify signedness and sizes for time_t, suseconds_t,
intptr_t, long and the MicroHs C representations in the native ABI manifest;
this profile is qualified on x86_64 GNU/Linux LP64.

Source preparation is inventory → explicit patches → profile inventory. The
Python helper copies original inputs and records hashes; it does not rewrite
Haskell, C or headers. Eight inline recipe records cover the actual source
boundaries at 1.0.0.0, 1.0.0.2, 1.0.0.3, 1.0.0.4, 1.0.0.6, 1.1.0.0,
1.1.0.2 and 1.1.1.0. Shared native patches retain common code once; small era
patches and explicit Hugs patches preserve each released layout. Patch contexts
must match with zero fuzz. Known line offsets across those pinned sources are
benign and were checked by byte-for-byte comparison of all 28 prepared profiles,
their reconstruction inputs, inventory JSON and Hugs profile manifests.

Repair the owning conversions: Real CTime values convert exactly through
Rational, unbounded ClockTime seconds are checked before narrowing, calendar C
failures are checked before reading struct tm. On the selected GNU libc, mktime
failure is distinguished by whether it normalized `tm_wday`, so valid -1-second
dates remain usable even when timezone initialization leaves errno set. The Hugs
provider similarly checks its actual primitive results and Int32 narrowing. Its
upstream Int32 ABI is retained rather than silently wrapping wider timestamps.

Carry the small verified official fixes into affected older sources: %s epoch
formatting in 1.0.0.0, one-based %j ordinal days in 1.0.*, zero-year/month clock
addition before 1.1.1.0, and the +14-hour timezone ceiling before 1.0.0.4.
Normalize negative picosecond borrowing in addToClockTime. Record each applied
repair and the original source hashes in the package inventory. Original archive
sources remain available for reconstruction and comparison.

## Qualification and consumer follow-through

Three focused installed checks run for every release and profile through normal
automatic tvp/catalogue: actual calendar/UTC/local/negative/range conversions;
clock arithmetic, records and enum/index interfaces; and real clock/locale
formatting. Native MicroHs retains 2038 and exact wide-second checks. Hugs checks
its supported endpoints and clean out-of-range rejection. Clock reads are
compared with actual owned Coreutils clock bounds. Child exit statuses and failed
assertions stay failures. No full upstream suite is added.

Production preparation, generated modules, headers, native support and helpers
install before the artifact split. Finalization copies and repairs the owned
output. Tests consume the final package; test-only edits reuse production data.
Buildbot owns all actual Configure, compiler, preprocessor, hsc2hs, package and
runtime execution. Local work uses source preparation/audits and evaluation.

After validation, use this ClockTime provider in GHC's separately owned
Directory/base stat adapter, preserving signed timestamps, path/symlink/error
semantics and the actual time_t ABI. Keep that adapter outside core MicroHs to
avoid a compiler/provider cycle. Continue the genuine GHC compiler/library/runtime
source ladder, then connect source-built ShellCheck production/development
profiles. Keep #541/#491/#473 open for unfulfilled profiles and consumers.
