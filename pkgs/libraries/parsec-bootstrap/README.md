# Complete Parsec source providers

These are the complete, separately selected MicroHs source-module profiles of
Parsec2.1.0.1 and3.1.18.0. They are actual upstream libraries, rather than the
always-backtracking semantic subset used by the reference GHC bootstrap.
The providers advance [#518](https://github.com/trayanr/tvp/issues/518), the source
GHC ladder [#491](https://github.com/trayanr/tvp/issues/491) and the eventual
ShellCheck production/development migration [#473](https://github.com/trayanr/tvp/issues/473).

| Era | Official archive | Bytes | SHA256 |
| --- | --- | ---: | --- |
| 2.1.0.1 | https://hackage.haskell.org/package/parsec-2.1.0.1/parsec-2.1.0.1.tar.gz | 15430 | 2d85e5b5c8b2b1f341037ce67e1db7fa47b31c083136796cfef9e5b945c656df |
| 3.1.18.0 | https://hackage.haskell.org/package/parsec-3.1.18.0/parsec-3.1.18.0.tar.gz | 37601 | 402f9f133a71462678f9c257934f504f55e441d70c54a73ee70582182450d0af |

Both archives independently match all-cabal-hashes size/hash metadata and their
Cabal versions. The old Cabal file declares BSD3, but its actual preserved LICENSE
contains the two-clause text; package license metadata follows that text. The
modern archive explicitly declares BSD2. All original notices are retained.

## Feature and component inventory

| Supported interface | 2.1.0.1 | 3.1.18.0 |
| --- | --- | --- |
| Authored public modules | All10 legacy modules | All25 modern and legacy facade modules |
| Input | String and arbitrary token lists | General Stream, String, strict/lazy ByteString and Text |
| Core | Original consumed/empty replies, committed choice, explicit try, lookahead, labels, source positions and parser user state | Complete core plus ParsecT transformer integrations |
| Toolkit | Full Token/Language records, expression operators and existential permutation tree | Full generic toolkit plus every legacy adapter |
| Base class interfaces | Original primitives behind real Functor/Applicative/Alternative/MonadFail/MonadPlus | Original modern instances, including Semigroup/Monoid and lifted Reader/State/Error/Cont/IO |
| Dependencies | Actual MicroHs base source provider | Actual MicroHs base/ByteString/Text source provider and mtl2.3.2 with its actual transformers0.6.3.0 |
| Build flags | None | None |
| Executables | None upstream | None upstream |
| Upstream tests | None shipped as a suite | Four opt-in components; full tasty/tasty-hunit/deepseq acceptance is separate from the focused checks |
| Documentation | Preserve complete supplied source/metadata/notices | Preserve supplied README/ChangeLog and Haddock-bearing sources |

The old library omits Token/Language only under nhc98. That condition does not
apply here: both supported APIs are installed and exercised. The source/API
boundary is encoded in two complete independent builders, not a major-version
assumption or a replacement library.

Old Parsec predates modern Monad superclasses. Its owning patch supplies
Applicative and Alternative through the existing parsecReturn/ap and
parsecZero/parsecPlus, and moves its existing parsecFail method into MonadFail.
The original consumed/empty reply and error machinery stays intact. The audited
old source manifest also spaces its one actual `not.null` composition during
source preparation, preventing MicroHs's record-dot parser from grouping it as
field selection. No backtracking rule, state transition or assertion is
replaced. The modern library source is unpatched.

Only modern Prim.hs has a CPP procedure boundary: its pre4.13 Monad.fail method
must be excluded for the qualified base API. The declared source-built cpphs1.20.9
preprocesses every modern module with the inspected base API predicate4.19.1.
No fake GHC macro is introduced. MicroHs supports extensions by default; tests
use no invented GHC switches. Its existing Safe/Trustworthy pragma handling does
not establish GHC Safe Haskell enforcement. Compiler/profile qualification beyond
this source interface remains on #491/#495 and this package issue.

## Providers and artifact boundary

The installed source-path manifest records actual provider roots. The old era
retains its MicroHs base source root; the modern era additionally retains mtl and
the identical transformer provider used by that mtl. MicroHs's complete shipped
source libraries provide ByteString/Text in this construction profile; these are
not independently versioned Nixpkgs Haskell packages or duplicate class shims.
Native GHC/Cabal library/package-database registration and rendered Haddock need
the later qualified GHC toolchain and remain open on #518/#491. No other
architecture is claimed by this x86_64 GNU/Linux construction qualification.

Production verifies exact Cabal/public-module/file inventories, preserves full
reconstruction sources, applies the owning old compatibility patch or modern CPP
procedure, and installs all modules/docs/notices before the artifact split.
Finalization copies the artifact and checks paths. No compiler is executed in
production, no Hackage package is fetched during a build, and no new binary
compiler seed is introduced. The explicit Haskell source providers are runtime
source-interface dependencies, not an ELF RPATH claim.

Three installed native consumers per era qualify meaningful behavior and directly
import every public module across the suite. They distinguish committed choice
from the reference's always-backtracking shim, exercise actual parser/error/state
interfaces, token/language records, expression/permutation parsing and the
historical genprimopcode-shaped API. The modern suite also checks all four stream
file helpers, Unicode/chunks/custom streams and every lifted mtl integration.
All compilation/execution belongs to ordinary automatic catalogue CI. Source
inspection, patch/manifest checks, evaluation and shell syntax checks alone do not
claim runtime success. Full upstream suites are not launched automatically.

After validation, GHC's actual genprimopcode should import the declared legacy
Parsec interface directly instead of selecting the reference shim or fabricating
GHC version macros. GHC's authored Lexer.x still needs a source-built Alex route;
providing this library alone does not complete the compiler or ShellCheck chain.
