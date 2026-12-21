# GHC 8.8.4 native source procedure

This complete `configure`/`ghc.mk`/installation era adapts Andrea Bedini's
`ghc88/default.nix` and parser regeneration procedure at
`5ae701d7bc208637aee225dfd11d606718cf218c`; attribution and license are retained
under `bootstrap/haskell`. It does not import the earlier TVP builder or reuse
a binary Haskell distribution. The official source is
<https://downloads.haskell.org/~ghc/8.8.4/ghc-8.8.4-src.tar.xz>, 19,395,252 bytes,
SHA256 `f0505e38b2235ff9f1090b51f44d6c8efd371068e5a6bb42a2a6d8b67b5ffc2d`.

The bootstrap compiler is the qualified GHC8.0.2. Native mtl2.2.2 has that
compiler's ABI and belongs to an isolated build-host package database; the target
GHC8.8 libraries are built from their own authored sources. Happy1.19.12 and
Alex3.2.5 reproduce the shipped grammar products with strict source comparisons.
LLVM7.1.0 is the source-era backend required by configure, qualified by CI547.
The selected complete GNU9 base supplies actual compiler/runtime providers.

The source release includes its core STM, text, parsec, mtl, ghc-compact,
ghc-heap and libiserv libraries. The optional `parallel` repository is separately
pinned to the release's exact gitlink
`4a04f41b7e2857ab8a09bcb8ed0b346516b0c817` in GHC commit
`6cf8f835267581d551ca6695b3b02c34797e2cf4`; its source archive SHA256 is
`d6c4b0c7ba4ac2fe87e96cf922fc4a3994a1416dc6ac3cb1092799470c836de8`.
The old GHC8.0 random/vector/primitive/DPH package selection is not this era's
package manifest. Bundled authored libffi is
`libffi-3.99999+git20171002+77e130c.tar.gz`, SHA256
`89f6efa5f1a0a5fa7f0191aecdba46eb1c78ef932fbf66a98de4ab99d2c1556f`.
It supplies the stage's native FFI interfaces; no earlier libffi layout is assumed.

## Feature and profile coverage

| Interface | Selection and intended installed coverage |
|---|---|
| Compiler ABI | Static, profiled, dynamic and profiled/dynamic compiler choices, each with integer-gmp/integer-simple and registered/unregisterised choices. Existing selector aliases remain; there are sixteen distinct ABI profiles before the two additional split-object selectors. |
| Library/RTS ways | Vanilla, profiling, dynamic and combined profiling/dynamic libraries, with the corresponding threaded, eventlog, debug and ticky RTS capabilities. Combined ways use explicit source-owned integration rather than claiming upstream supplies a fourth local iserv automatically. |
| Native execution | Native code generator and LLVM7 for registered profiles, unregistered via-C, GHCi, Template Haskell, compiler API, hsc2hs, hpc, ghctags and installed helper libraries. Profiled hosts use the actual external interpreter and retain their upstream debugger restriction. |
| Local external interpreter | Real vanilla, profiling, dynamic and combined helpers; installed checks exercise the corresponding Template Haskell and interactive interfaces. |
| NUMA | Existing declared numactl2.0.19 provider enabled for the source-supported runtime integration, with installed metadata and bounded threaded behavior checks. |
| Object splitting | Default upstream split-sections mode, including unregisterised profiles, and separately selectable registered `splitObjects` / `splitObjectsIntegerSimple` profiles. The two modes are mutually exclusive; only split objects require the native code generator. |
| Documentation | Original Haddock/library HTML, Hoogle and built-in hyperlinked source enabled. The newer Haddock hyperlinker does not require the old external HsColour renderer. Authored manual sources remain installed. |
| Native dependency ownership | GMP when selected, ncurses, Binutils/BFD and its declared libraries, NUMA, exact LLVM7 tools and target compiler/runtime paths are explicit. Artifact compilation/original installation and final prefix/runtime/package-database repairs remain separate. |

Three bounded installed suites cover interfaces/source regeneration/package
ways, native runtime consumers, and compiler/development tools. They include
real FFI, GHCi/Template Haskell, external interpreter ways, integer semantics,
profiling/debug/eventlog behavior, registered native/LLVM and unregisterised via-C consumers, supported split
modes, compiler API, hsc2hs/HPC/Haddock and core package integrations. Normal automatic
CI owns compilation, finalization and execution of these checks. Full GHC
upstream regressions are opt-in and are not production build steps.

Split-sections is implemented by the NCG and LLVM emitters. The via-C emitter
accepts the flag without implementing per-function Haskell section emission;
its authored C/RTS sources still receive the build system's section flags.
GHC8.8.4's `DynFlags.makeDynFlagsConsistent` explicitly rewrites both native
and LLVM requests to C for unregisterised targets. Those profiles retain
optimized C execution and generated-source assertions, plus a requested-LLVM
fallback check; they do not claim Haskell section splitting or LLVM execution.
Registered profiles keep real LLVM optimizer/code-generator/section checks.
This is a verified upstream compatibility constraint for all GHC8.8.4 unregisterised
profiles, not a feature excluded for build cost or worker capacity.

For native foreign-C compilation, ordinary `-optP` macro/include options
(`-D`, `-U`, `-I`, and paired `-include`) retain their GCC-driver spellings
and argument order. This preserves upstream #16737's forwarding behavior while
allowing the declared driver to inspect the actual options under its hardening
policy. Other raw CPP options retain the upstream `-Xpreprocessor` route and
the driver's existing rejection under an active policy. No hardening policy
or shared provider is disabled or changed. Installed checks exercise the
macro/header behavior through a real foreign-C/FFI consumer and retain a
negative opaque-option check.

The safe foreign-call lowering retains GHC #19237's virtual-register
protection, backported from
[f192e623](https://github.com/ghc/ghc/commit/f192e623f579e09b7b5442cc707a40482b76e81e).
The sinking pass must evaluate capability-backed register arguments before
`suspendThread` releases that capability. The GHC8.8 backport recognizes the
exact RTS label emitted by its own lowering pass without changing the Cmm
grammar, code-generation protocols or optimization settings. A bounded installed
regression compiles and runs the safe-FFI stress case under the supported
threaded RTS capability count (implicit one for NOSMP, explicit N2 for SMP).
This repairs a verified upstream defect; a pass does not by itself establish
the cause of an unrelated compiler crash.

The stack layout pass also backports
[GHC #27447](https://github.com/ghc/ghc/commit/3f00f234d0d5b3b3b2a23a5dc70ce372eb9bbdb4).
It forgets a local register's old stack location when an unsafe C call writes
the register. The installed check follows a two-node Cmm traversal and
verifies that the new value survives procedure splitting.

The artifact preserves the empty `package.cache.lock` installed by upstream's
read-only package-database interface and removes its binary `package.cache`.
Finalization regenerates that cache from the relocated text registrations.
Installed checks verify both sides of this split and retain the lock-file
assertion rather than discarding upstream metadata.

For the reproducible unregisterised stage2 crashes recorded by CI551/552,
normal CI enables a per-process 256MiB soft core limit (their recorded limit
was zero). On build failure, a bounded helper reads the existing stage2 ELF
headers and symbols around the known kernel-reported fault locations before
Nix removes the build tree. It never executes a target and preserves Make's
failure status. Core capture and symbol evidence are diagnostics, not a claim
that the compiler defect is repaired. Registered builds keep their normal core
policy; compiler flags, assertions and complete profile coverage are unchanged.

## Outstanding supported integrations

| Blocker | Exact outstanding source scope |
|---|---|
| [#612](https://github.com/trayanr/tvp/issues/612) Haskell network2.6 / proxy compatibility | `libiserv`'s optional network flag exposes Remote.Message/Remote.Slave and remote-iserv/iserv-proxy. It needs network>=2.6<2.7 built for the target GHC ABI, plus a verified resolution of the proxy's stale containers<0.6 bound versus this release's bundled containers0.6.2.1. Local external iserv remains enabled. |
| [#608](https://github.com/trayanr/tvp/issues/608) elfutils/libdw | Optional RTS DWARF stack unwinding and its actual dwfl interface. |
| [#606](https://github.com/trayanr/tvp/issues/606) Sphinx | Authored rendered manual HTML/man output. |
| [#516](https://github.com/trayanr/tvp/issues/516) TeX | Manual PDF, in addition to the Sphinx prerequisite. |

A missing integration is outstanding package work, not a feature reported as
passed. The remote network input is explicitly blocked until its provider and
compatibility work qualify. Neither build cost nor worker capacity justifies an
exclusion. Broader GHC versions and the complete route through later compilers,
Hadrian/Cabal/Haskell libraries and ShellCheck remain open on #491/#473. This
stage stays in the held full Haskell draft; no intermediate stage is merged.

DTrace is excluded only for this native GNU/Linux platform: upstream
`configure.ac` accepts its probes on Darwin, FreeBSD and Solaris and rejects
`--enable-dtrace` elsewhere. Darwin frameworks and Windows DLL/MinGW facilities
likewise belong to other target platforms.
