# Complete old-locale source construction profile

This family provides every public interface in all eight official old-locale
releases, 1.0.0.0 through 1.0.0.7. It is the smallest source-library prerequisite
for complete old-time/System.Time in the GHC source route (#491), under the
existing ShellCheck source/development claim (#473). Broader native GHC/Cabal
registration remains tracked on [#539](https://github.com/trayanr/tvp/issues/539).

Official Hackage archive versions and SHA256 hashes are verified against
independent hackage-content downloads. Retain each archive's original Cabal
metadata, Setup.hs, LICENSE and complete source; 1.0.0.6/7 also ship a changelog.
No release carries generated compiler artifacts, C/FFI or extra source modules.

## Features and source boundaries

Every release exposes the complete System.Locale module: TimeLocale constructor,
all eight record fields, Eq/Ord/Show, defaultTimeLocale, iso8601DateFormat and
rfc822DateFormat. Preserve seven weekday pairs, twelve month pairs, seven
interval pairs, AM/PM and all four format strings. Custom and non-English
records remain supported. Upstream does not provide a Read instance, date
parsing/rendering, operating-system locale loading or another optional backend.
Those are not removed features. Actual calendar/time formatting belongs to the
separate old-time package.

| Releases | ISO date/time separator | Upstream compiler policy |
| --- | --- | --- |
| 1.0.0.0/1 | SPACE | Plain Haskell source |
| 1.0.0.2/3 | T | Plain Haskell source |
| 1.0.0.4/5 | T | GHC-specific Safe pragma |
| 1.0.0.6/7 | T | GHC-specific Safe pragma plus Cabal base predicate |

One complete builder covers this common source layout/procedure. Literal table
options record the small observable and compiler-policy differences, and source
inventory checks verify them independently before preprocessing. Do not repair
the historical SPACE behavior to match newer releases.

For 1.0.0.6/7, nest the original Safe/Cabal expression under a real GHC guard.
The declared source-built cpphs preprocesses every module with __MHS__, without
inventing __GLASGOW_HASKELL__ or a MIN_VERSION_base predicate. Original source
and genuine GHC policy remain preserved in the reconstruction source. This
qualifies MicroHs's portable source API; it does not claim GHC Safe-Haskell
analysis or a native GHC/Cabal ABI.

Archived Cabal base constraints evolve from unbounded base (0/1), >=3 and <5
(2–5), >=4.2 and <4.8 (6), and >=4.2 and <4.9 (7). Hackage's later revision of
1.0.0.7 relaxes its upper bound to <5; the archive's metadata stays unchanged.
The deliberate source-module profile uses the actual qualified MicroHs Prelude
API. It is not a Cabal solver invocation that pretends to meet another base ABI.

## Installation and automatic qualification

Install the complete preprocessed System.Locale module under
lib/old-locale-bootstrap/src. Preserve the original reconstruction source,
license, module list and source inventory in share/. Production preparation uses
the declared cpphs; the MicroHs compiler is an explicit test dependency. No
Haskell compiler binary or GHC package database is installed by this library.
Install production data before the artifact split; finalization copies the
artifact and checks declared output paths. Test-only edits reuse both production
outputs.

Three small installed consumers run for every release through ordinary automatic
tvp/catalogue: locale tables/defaults; public ISO/RFC helpers with the historical
separator boundary, natively and serialized; and custom-record construction,
Unicode, updates and Eq/Ord/Show. No full upstream suite is added. Local work uses
source audits and evaluation only; Buildbot owns all compilation/execution and
signed publication.

## Consumer follow-through

Complete old-time genuinely imports System.Locale and declares old-locale1.0.*;
its CalendarTime/TimeDiff/string-formatting APIs need this real provider. Latest
official old-time is 1.1.1.0; older releases remain selectable source-era work,
not an excuse to replace the locale API with a copied shim.

GHC6.2.2 uses ClockTime = TOD Integer Integer (seconds/picoseconds), and its own
Directory/base adapter must obtain real stat timestamps, preserve signed values
(including valid -1 seconds), filesystem errors and the actual time_t ABI.
That adapter belongs outside core MicroHs: depending on old-time from the core
compiler would form a provider cycle. The cpphs-only UTC Int stub is not a proper
public time package. After this prerequisite lands, continue honest old-time and
GHC source construction, then connect source-built ShellCheck's production and
development profiles to those providers. Keep #539/#491/#473 open for their
unfulfilled profiles and consumers.
