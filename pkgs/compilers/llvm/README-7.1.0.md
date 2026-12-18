# LLVM 7.1.0 core

GHC 8.8.4's `configure.ac` requests LLVM major **7**. The official LLVM 7.1.0
patch release satisfies that backend contract; a modern opaque-pointer LLVM
does not. This entry supplies the standalone core SDK prerequisite. Separately
released Clang, extra tools, LLD, compiler-rt, libc++, libc++abi, libunwind,
Polly, OpenMP and LLDB remain outstanding project work on
[#305](https://github.com/trayanr/tvp/issues/305). No Clang7 alias is published
from this core-only archive.

Source: <https://releases.llvm.org/7.1.0/llvm-7.1.0.src.tar.xz>, 28,313,784 bytes,
SHA256 `1bcc9b285074ded87b88faaedddb88e6b5d6c331dfcfb57d7f3393dd622b3764`.
Its detached signature matches historical Tom Stellard key
`474E22316ABF4785A88C6E8EA2C794A986419D8A`, obtained from LLVM's official
historical release-key publication. The April 17, 2019 signature predates the
key's May 3 expiry. GPG reports a valid signature and an expired key; no trust
or digest policy was bypassed, and this does not certify a new signer identity.
The archive hash also matches the independently published MacPorts record.

LLVM7 owns a complete independent CMake procedure, rather than importing a
3.7 or modern LLVM builder. Its declared source-owned GCC9 construction base
and actual GCC9 runtime support the C++11 SDK. Upstream explicitly requires
Python2.7 and rejects Python3; that native provider is selected for its build
and authored bindings. The current CMake provider needs an explicit minimum
policy override and a source-owned CMP0051 update. The latter filters object
generator entries only while inspecting source properties, preserving target
object dependencies. Source audits alone do not establish build success.

| Interface | Selection |
|---|---|
| Standard backends | AArch64, AMDGPU, ARM, BPF, Hexagon, Lanai, Mips, MSP430, NVPTX, PowerPC, Sparc, SystemZ, X86 and XCore |
| Experimental backends | ARC, AVR, RISCV and WebAssembly, explicitly selected in addition to `all`; their upstream experimental status is retained. Nios2 is excluded for the verified source blocker below |
| SDK | Installed C/C++ headers, original `llvm-config`, original CMake exports, static component archives and complete `libLLVM-7.1.so` |
| Execution | MCJIT, ORC v1, native disassembly, interpreter with declared libffi, Intel JIT events and Linux Perf JIT events |
| Other integrations | zlib compression, ncurses terminfo, libxml2 manifest merging, libLTO and GNU `LLVMgold.so` |
| Tools | Original LLVM tools, utilities, examples, TableGen and FileCheck |
| Bindings | Authored Go bindings in upstream `byollvm` mode and original `llvm-go` helper; authored Python2 ctypes modules |
| Documentation | Authored sources and generated Doxygen HTML |
| Construction choices | Threads, PIC, exceptions, RTTI, assertions, real expensive checks and retained debug symbols; profiling/assertion/debug choices are overridable |

Unlike LLVM3.7's unfinished scaffold, LLVM7's WebAssembly backend is a
source-supported selectable target and is enabled. All fourteen standard backends and four compatible experiments are selected.
The sole excluded experiment is Nios2, for the verified source blocker below. Target selection does not provide platform sysroots or
certify execution on all target architectures.

CI539 confirms the Nios2 experiment does not compile against its own release's
MC interfaces: `applyFixup` and `mayNeedRelaxation` omit the required subtarget
arguments, leaving the backend abstract. Its unfinished object support is a
separate substantive blocker: there is no MCCodeEmitter source or registration,
`getRelocType` always returns zero, `writeNopData` returns success without
writing requested padding, and the fixup adjustment defaults to zero even for
data/32-bit fixups. A signature-only change would therefore not supply usable
object output. Nios2 is excluded specifically for LLVM7.1.0; its authored
source stays installed and its actionable implementation work remains on
[#305](https://github.com/trayanr/tvp/issues/305). Restoring it requires coherent
encoding/relocation/padding semantics and focused emitted-object coverage,
rather than disabling assertions or emitting placeholder values. LLVM later
[removed this backend in 8.0](https://releases.llvm.org/8.0.0/docs/ReleaseNotes.html#changes-to-the-nios2-target).
This source constraint does not apply to the other four experiments or change
the native X86 backend needed by GHC8.8.4.

LLVM7 implements `LLVM_ENABLE_EXPENSIVE_CHECKS` itself. Its
`EXPENSIVE_CHECKS` and `_GLIBCXX_DEBUG` flags also affect SDK consumers, so
the recipe exports both through the actual `llvm-config` and CMake
`LLVM_DEFINITIONS` interfaces. Static and shared consumers use the same ABI.

CI538 exposed libstdc++9's known self-move assertion while TableGen shuffles
intrinsic records with expensive checks. The narrowly adapted upstream fix
[35bf23e965508a6ca00009ca45ba882d1ba7808c](https://github.com/llvm/llvm-project/commit/35bf23e965508a6ca00009ca45ba882d1ba7808c),
reviewed as D98167 for LLVM PR37652 / GCC PR85828, adds its guarded shuffle
helper and redirects this era's four presort calls. Its helper is retained
verbatim; zero-offset swaps are skipped while randomization, assertions and
both expensive-check ABI flags remain enabled. The installed CMake consumer
forces zero offsets on nested-vector records and checks sorted payloads;
both original TableGen intrinsic generators also reproduce the installed
complete tables byte for byte. The backported helper carries its original
Apache2 license with LLVM exceptions in `share/licenses/llvm/shuffle-backport-LICENSE.TXT`;
the LLVM7 release's original license remains alongside it.

Supported incompatible construction choices remain selectable through the
ordinary recipe overrides; no C++ ABI is silently substituted.

CI540 reached the installed example build and exposed an invalid implicit C++
conversion from the declared GCC unwinder's `void *` language-specific data to
`const uint8_t *`. A local source patch adds the required explicit cast in
ExceptionDemo, preserving the pointer and all personality/catch/cleanup logic.
CI545 then exposed a stale explicit GEP type in the same example's IR builder.
After selecting the exception's type-info member, the pointer addresses its
`{ i32 }` type-info structure. The next GEP now supplies `ourTypeInfoType`
instead of `i8*`, yielding the intended `i32*` for the existing load and printer.
The native exception layout, byte offset, personality and cleanup/catch logic
are unchanged; typed-IR assertions remain enabled.

The ordinary installed development suite runs the actual `examples/ExceptionDemo`
with its documented `2 3 7 -1` cases and checks the exception trace with a bounded
runtime. All examples remain enabled and use the original installation rules.

LLVM7's default `llvm-config` link mode selects the installed monolithic
`libLLVM-7.1.so` through `LLVM_LINK_LLVM_DYLIB=ON`. Explicit `--link-static`
continues to select the complete component archives. In this upstream era,
building the monolithic library alone does not make `--link-shared` select it;
the link-mode option is also required. Both static and shared MCJIT/ORC SDK
consumers remain covered, including their reported modes and library paths.

The SDK patch exports actual declared native provider paths rather than
inventing `-l/absolute/path` names or depending on host library discovery.
LLVMSupport owns terminfo and zlib, Interpreter owns libffi and
WindowsManifest owns libxml2. Optional LineEditor, OProfile and exegesis
providers are wired to their owning components when supplied. `llvm-config`
reports the interpreter and optional component providers alongside the
upstream Support/WindowsManifest libraries. Its source-root field points to
the installed authored sources; the build-tree root remains separate from the
original installed `--obj-root` prefix behavior.

The Python modules are upstream's work-in-progress subset of the LLVM C API,
not a claim of complete bindings. A narrow source patch replaces their stale
3.4 library version and host search with this installed SDK's relative
`libLLVM-7.1.so`, and updates disassembler initialization to the actual
eighteen-target installed inventory. The installed test consumes their original bitcode
reader and original x86 disassembly assertions. Go uses the authored C API
binding, declared compiler and SDK flags, without fetching modules.

Compilation, original installation and provenance collection produce the
artifact. Finalization repairs installed ELF/archive/text prefixes and runtime
paths in a separate output. The raw CMake cache remains in the artifact;
the operational final output drops it. Cross-target binary fixtures in the
installed authored sources are data and do not enter host ELF relocation.

Three bounded installed suites exercise the installed SDK and real CMake
consumer, all eighteen target registrations and libxml2 manifest merge; LLVM7 typed IR
and the exact upstream GHC calling-convention fixture; and static/shared
MCJIT and ORC v1, interpreter FFI, actual Gold LTO, Python and Go consumers.
They run through normal automatic CI. The full upstream suite is opt-in and
is not part of production compilation.

Supported features requiring missing providers remain outstanding:

| Prerequisite | Exact LLVM7 scope |
|---|---|
| [#605](https://github.com/trayanr/tvp/issues/605) libedit | LineEditor editing/history interface |
| [#606](https://github.com/trayanr/tvp/issues/606) Sphinx | Authored reStructuredText HTML and man pages |
| [#607](https://github.com/trayanr/tvp/issues/607) Qt | Doxygen compressed-help format and qhelpgenerator |
| [#588](https://github.com/trayanr/tvp/issues/588) OCaml | OCaml4+, ocamlfind, ctypes0.4+ and optional ocamldoc |
| [#590](https://github.com/trayanr/tvp/issues/590) Graphviz | Doxygen DOT graphs and declared viewer interfaces |
| [#592](https://github.com/trayanr/tvp/issues/592) OProfile | libopagent registration of JIT-generated code |
| [#611](https://github.com/trayanr/tvp/issues/611) libpfm4 | llvm-exegesis hardware performance measurements |

Nullable providers preserve these interfaces for later prerequisite work; a
disabled missing integration is not a successful placeholder. Separately
archived projects also retain their supported feature work on #305, including
LLDB's SWIG/libedit dependencies and OpenMP offload's libelf prerequisite
[#608](https://github.com/trayanr/tvp/issues/608). No build-cost or worker-size
exclusion is claimed.
