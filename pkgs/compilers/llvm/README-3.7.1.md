# LLVM 3.7.1 core

GHC 8.0.2 records supported LLVM **3.7** in `configure.ac` and compares its
major/minor pair in `compiler/llvmGen/LlvmCodeGen.hs`. Its version reader ignores
the patch number. The official LLVM 3.7.1 core archive is therefore the selected
patch release, rather than substituting LLVM 3.0 or a modern IR dialect.

Source: <https://releases.llvm.org/3.7.1/llvm-3.7.1.src.tar.xz>, 14,592,544 bytes,
SHA256 `be7794ed0cec42d6c682ca8e3517535b54555a3defabec83554dbc74db545ad5`.
The official detached signature cryptographically matches historical Tom
Stellard key `11E521D646982372EB577A1F8F0871F202119294`. The present LLVM keyring
omits that old key; an isolated audit imported its public key by issuer ID from
the Ubuntu keyserver. GPG reports `VALIDSIG` and an expired key, whose signature
predates expiry. This is signature matching, not a new identity certification;
no digest or trust policy was bypassed.

This era has a native C++ `llvm-config`, C++11 sources, MCJIT/ORC, a different
target inventory, new zlib/terminal/line-editor integrations and an installed
CMake package graph. Its complete independent CMake procedure retains both
static components and a monolithic shared SDK. It does not import the 3.0 or a
modern LLVM builder. The source-owned GCC9 base and its actual C++ runtime are
explicit. The original CMake minimum-policy override and a source-owned
CMP0051 update permit the declared modern CMake provider. The latter filters
object-generator entries only while inspecting source properties; the real
target object dependencies remain intact. Source checks do not certify
successful compilation.

| Interface | Selection |
|---|---|
| Targets | All fourteen targets in upstream's `LLVM_ALL_TARGETS`; the unusable WebAssembly experiment is excluded for the source constraint below |
| SDK | Installed C/C++ headers, original `llvm-config`, complete CMake package exports and static component archives |
| Shared interfaces | `libLLVM.so.3.7.1`, `libLTO.so` and the real GNU linker plugin `LLVMgold.so` |
| Execution | Native X86 MCJIT, actual ORC MCJIT-replacement, interpreter and declared libffi external calls |
| Runtime features | Threads, PIC, exceptions, RTTI, assertions, zlib, terminfo and native disassembly |
| Optional compiler profiles | Profiling instrumentation, assertion/expensive-check selection and retained debug symbols |
| Tools | Original optimizer, assembler/disassembler, code generators, TableGen, FileCheck and original utility/example targets |
| Bindings | Authored Go bindings, using upstream's documented `byollvm` mode against the installed SDK |
| JIT events | Bundled Intel JIT event implementation; an external profiler remains an optional consumer |
| Documentation | Authored sources and generated Doxygen HTML; additional renderers retain the exact outstanding scope below |

LLVM 3.7's CMake build does not provide the later
`LLVM_ENABLE_EXPENSIVE_CHECKS` option. Its original Make procedure implements
that choice with `_GLIBCXX_DEBUG` and `XDEBUG`. Both flags are retained in the
compiled C++ ABI and exported through `llvm-config --cxxflags` and the actual
installed CMake `LLVM_DEFINITIONS`. The installed CMake consumer checks that
SDK, rather than replacing it with a fabricated configuration.

The 3.7.1 archive also ships an experimental WebAssembly directory outside
`LLVM_ALL_TARGETS`. Its README describes a very early development scaffold.
CI516 confirms its obsolete `processFunctionBeforeCalleeSavedScan` override
does not match the framework's `determineCalleeSaves` interface. Merely renaming
that hook would not provide a usable backend: `hasFP`, `emitPrologue`,
`emitEpilogue` and call-frame elimination all abort with `llvm_unreachable`
TODO stubs. TVP therefore excludes this experiment specifically for LLVM3.7.1,
whose instruction selector and instruction printer also abort unconditionally,
while retaining every target in upstream's standard `all` set. Its authored
source remains installed. The evidence and actionable upstream implementation
constraint remain recorded on [#305](https://github.com/trayanr/tvp/issues/305);
later LLVM versions require their own feature assessment.

The source-owned SDK patch binds non-system libraries to their owning
component targets with absolute declared provider paths: zlib and terminfo
belong to LLVMSupport, libffi to Interpreter, libedit to LineEditor and
libopagent to OProfileJIT. Installed CMake exports therefore carry these
dependencies into isolated SDK consumers. It also adds the interpreter and
enabled optional component providers to `llvm-config --system-libs`, retaining
absolute paths rather than manufacturing `-l` names; upstream's generator
otherwise reports only LLVMSupport's libraries. The original source-root
field points to the installed authored source inventory. `--obj-root` retains the upstream installed-prefix behavior; the
compiled build-tree root remains separate so an installed SDK is not mistaken
for a development tree.

Compilation, original installation and provenance collection produce the
artifact. Finalization repairs installed ELF/archive/text prefixes and runtime
paths in a separate output. Raw CMake evidence remains unchanged in the
artifact; the final operational tree drops that cache. Cross-target binary
fixtures in authored source stay data and do not enter host-ELF relocation.
Debug symbols requested by the profile are preserved.

The three ordinary installed suites check SDK/feature contracts and a real
CMake consumer; LLVM3.7 typed-load IR, optimizer/code-generator execution and
the pinned upstream GHC calling-convention assertions; and separate static
MCJIT/ORC execution, shared-library execution, interpreter FFI, GNU LTO and a
real Go-binding consumer. Runtime checks are bounded. The full upstream suite
remains an explicit opt-in action and is not part of production compilation.

Supported integrations still requiring public TVP providers remain open:

| Prerequisite | Exact LLVM3.7 scope |
|---|---|
| [#605](https://github.com/trayanr/tvp/issues/605) libedit | Native LineEditor editing/history interface |
| [#606](https://github.com/trayanr/tvp/issues/606) Sphinx | Authored reStructuredText HTML and man pages |
| [#607](https://github.com/trayanr/tvp/issues/607) Qt | Doxygen's optional compressed-help format and qhelpgenerator |
| [#588](https://github.com/trayanr/tvp/issues/588) OCaml | OCaml4+, ocamlfind, ctypes0.4+ and optional ocamldoc |
| [#590](https://github.com/trayanr/tvp/issues/590) Graphviz | Doxygen DOT graphs and declared viewer interfaces |
| [#592](https://github.com/trayanr/tvp/issues/592) OProfile | libopagent registration of JIT-generated code |

Nullable providers wire these source-supported integrations when their owning
prerequisites become available. They are outstanding features, not successful
placeholders. LLVM3.7 core no longer has the old external udis86 extension or
the old Groff PostScript-manual procedure. Clang, LLDB and Polly are separate
upstream source projects absent from this core archive; their broader LLVM
[#305](https://github.com/trayanr/tvp/issues/305) work remains open.
