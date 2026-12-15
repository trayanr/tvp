These are three focused suites for the installed GHC 7.8.4 package. This
source era owns its complete test procedure and fixtures; it does not import
an older compiler procedure or run the upstream testsuite. Automatic CI owns
compilation, execution and signed publication of each exact output.

The suites cover every selected compiler host, Integer ABI and registration
profile. Tiny compiler, interpreter, callback, debugger and runtime invocations
have a 120-second limit with a five-second termination grace. The real LLVM
compilation has its separate 300-second limit. Locale, time zone, terminal data
and home directory are explicit; ambient GHC and runtime library paths are
cleared.

Source contracts are audited against the official
[GHC 7.8.4 archive](https://downloads.haskell.org/~ghc/7.8.4/ghc-7.8.4-src.tar.xz),
SHA256 `c319cd94adb284177ed0e6d21546ed0b900ad84b86b87c06a99eac35152982c4`,
and the pinned optional sources declared in the family definition.

| Suite | Installed behavior and source contract |
| --- | --- |
| `interfaces` | Exact package IDs and selected Integer ABI; installed package database/cache; shared and static libraries for every declared RTS/library way; declared ncurses, GMP and bundled libffi providers; headers and interface readability; actual dynamic compiler linkage and BFD symbols; eight strict generated-source comparisons. |
| `consumers` | Real programs across all eighteen RTS ways plus the ticky interface: ordinary/profiled/debug/shared/threaded/eventlog combinations, including new `p_dyn`, `thr_p_dyn`, `l_dyn` and `thr_l_dyn`. Programs exercise Integer/Float/Double encoding, exceptions, arrays/maps/sequences, bytestring, transformers, generic data, dates, Cabal, XHTML, files/processes, foreign shell execution, parallel strategies, STM, random, primitive arrays and compatible vector/DPH interfaces. Runtime outputs, ELF dependencies, profile/ticky files and complete eventlog streams are checked. |
| `tooling` | Declared-shell Cabal scripts, hsc2hs C constants, compiler API, real CTAGS/ETAGS generation, actual NCG/split-object or unregisterised C code generation, real LLVM3.0 IR/optimization/code generation, foreign callbacks, BFD symbol identity, GHCi/runghc/debugger/TH where supported, HPC coverage, Haddock XHTML and actual profiled compiler execution. |

The four library ways are `v`, `p`, `dyn` and `p_dyn`. Dynamic profiling
consumers link and execute against the actual `_p` shared base library. A
profiled dynamic compiler API consumer uses both `-prof` and `-dynamic`;
selecting one flag must not discard the other. The source has no combined
`debug_p_dyn` RTS way, so that unsupported combination is not claimed.

Unregisterised builds retain all threaded RTS ways through the upstream
`NOSMP` path (`rts/ghc.mk:288-291`, `includes/stg/Regs.h`). Every threaded
consumer still exercises concurrent work and the exact fork/exec/wait child
exit status. Registered threaded modes run at both `-N1` and `-N2`.
`rts/RtsFlags.c:1170` excludes the entire `-N` option under `NOSMP`, including
`-N1`, so unregisterised threaded modes use the supported default capability
count of one. This is a source restriction, not a skipped threaded check.

Profiled compiler hosts retain compiled consumers in all compatible RTS ways,
while the verified interpreter information-table ABI restriction disables
GHCi/TH and the dependent DPH/vector compilation path. The default dynamic
and explicitly selected static hosts retain those features in registered and
unregisterised code generation. The original vector `ANN type SPEC
ForceSpecConstr` remains intact; no annotation or failed assertion is removed.

Important source-era boundaries:

- Base is 4.7.0.2; ghc-prim is 0.3.1.0; integer-gmp is 0.5.1.0 and
  integer-simple is 0.1.1.0. `integer-gmp/cbits/alloc.c` calls `SET_ARR_HDR`,
  whose profiling expansion in `includes/rts/storage/ClosureMacros.h` and
  `includes/rts/prof/LDV.h` references `era`. The vanilla archive must not
  contain this profiling reference and the profiled archive must contain it.
- `transformers-0.3.0.0` replaces the previously bundled mtl interface;
  the consumer exercises its actual `Control.Monad.Trans.State.Strict` API.
  The separately bundled extensible-exceptions and utf8-string packages are
  absent from this release manifest. Exception behavior is tested through
  base, and the UTF8 round trip uses base's `GHC.Foreign`/`GHC.IO.Encoding`
  interfaces. `Control.Concurrent.forkOn` replaces the removed `forkOnIO`.
- Cabal 1.18.1.5 lives in `libraries/Cabal/Cabal`. Its `ProgramInvocation`
  environment is `[(String, Maybe String)]`. The script fixture uses that
  real interface, preserving quote-sensitive arguments, environment, cwd,
  piped input, declared shell and execution with an empty tool path.
- `bin-package-db` still serializes `InstalledPackageInfo_ m`; a String-based
  database round trip and independent binary encode/decode exercise its
  actual Cabal1.18/binary0.7 interface. Hoopl3.10 unique-supply/map APIs and
  separate Haskell98/Haskell2010 Prelude wrappers are retained.
- Bundled libffi3.0.11 has libtool version6:0:0, hence `libffi.so.6`.
  Shared RTS, the provider and its relocated GNU `-rpath-link` belong in
  `lib/ghc-7.8.4/rts-1.0`; ELF and package metadata assertions use that layout.
- The eventlog parser consumes header types, every payload and the final
  end marker. It validates 32-bit thread IDs, the 16-bit STARTUP capability
  count, each new CAP_CREATE identifier and exact capability count, thread
  creation/run and forced-GC start/end events. `Trace.h` makes capability
  context events unconditional, and `RtsStartup.c` initializes tracing before
  scheduler capabilities, matching this release's writer.
- `utils/ghctags/Main.hs` takes `--topdir DIR --both FILE`, calls the real
  GHC parser/typechecker with `HscNothing`, and emits both CTAGS and ETAGS.
  A three-line module must produce unqualified and module-qualified answer
  tags at source line3, plus a qualified ETAGS entry. This fixture has no
  Template Haskell, so the check remains active for profiled compiler hosts.
- HPC's executable version is 0.67, from `utils/hpc/hpc-bin.cabal` and its
  generated `Paths_hpc_bin.version`; the installed library separately has
  version0.6.0.1. Coverage still requires a real generated `.tix` and report.
- Haddock2.14.3 uses the Ocean standard theme under `resources/html`.
  XHTML must retain the documented text, both local class/type instance
  sections and re-exported value anchor. `Xhtml/Utils.hs` still prefixes
  collapsible instance sections with `section.`; `Xhtml/Layout.hs` supplies
  their `i:` identifiers. The source parser is handwritten in this era and
  needs no generated Haddock lexer/parser comparison.
- Strict comparison covers five Happy1.19.4 parsers and three Alex lexers.
  Happy's qualified upstream Applicative correction already agrees with
  GHC's pristine products. No expected-source patch is applied. Normalization
  removes blank/location-marker lines only; every executable line must agree.

Optional package versions are parallel3.2.0.5, stm2.4.4, random1.0.1.1,
primitive0.5.2.1, vector0.10.9.1 and all eight DPH packages0.8.0.1. Checks
exercise boxed/unboxed/primitive/storable vectors, sequential and parallel
primitive arrays, the boxed unvectorised reference API, and real vectorisation
against both copy/vseg lifted implementations. The vectorised fixture covers
arithmetic and exported `min`, retaining the Ord/Eq superclass behavior.

Source review and rendering do not establish that the outputs pass. Only the
exact candidate's automatic CI results provide that evidence.
