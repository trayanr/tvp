# LLVM 3.0 core

The catalogue release `3.0.0` selects the official upstream **3.0** core archive.
Installed tools and `llvm-config --version` retain the actual upstream version.
The archive is [llvm-3.0.tar.gz](https://releases.llvm.org/3.0/llvm-3.0.tar.gz),
10,350,539 bytes, SHA256
`519eb11d3499ce99c6ffdb8718651fc91425ed7690eac91c8d6853474f7c0477`.
The official detached signature verifies cryptographically with the historical
Bill Wendling key `C13549BB82A17681BF7143C2B4468DF4E95C63DC`.
The current LLVM keyring omits that old key; its public key was obtained by
issuer ID from the Ubuntu keyserver in an isolated audit keyring. GPG reports
`VALIDSIG` and `TRUST_UNDEFINED`; this establishes a matching signature, not a
new identity certification. No digest or trust policy was bypassed. The
[official release announcement](https://lists.llvm.org/pipermail/llvm-announce/2011-December/000039.html)
identifies Bill as release manager.

This complete independent procedure uses this source era's original Autoconf,
GNU Make and installation rules. It does not import a modern LLVM recipe or
Nixpkgs build inputs. The source-owned GCC 9 base compiles the original C++98
interfaces with an explicit dialect. Its actual compiler/runtime provider is a
separate declared dependency, obtained from that selected base rather than a
nonexistent public GCC 9 alias. No source inspection established a need to
move this construction to GCC 4.9.

The dependent `newNode<NodeT>` call in `IntervalMap.h` needs the standard
`template` disambiguator, as in the
[upstream LLVM 3.1 source](https://github.com/llvm/llvm-project/blob/llvmorg-3.1.0/llvm/include/llvm/ADT/IntervalMap.h).
The type-selected `PointerUnion3::is<T>` and `get<T>` calls need the same
disambiguator, also present in
[upstream LLVM 3.1](https://github.com/llvm/llvm-project/blob/llvmorg-3.1.0/llvm/include/llvm/ADT/PointerUnion.h).
The narrow compatibility patches keep those operations unchanged. The original
Autoconf template also omits configured `CXXFLAGS` from later Make invocations;
the recipe preserves those C++ flags in `Makefile.config` and the original
`llvm-config --cxxflags` export. This retains the computed optimization, debug,
PIC, exception and RTTI flags without sending a C++ dialect flag to C consumers.

CFG predecessor/successor iterators return block pointers by value. Their
`reference` traits are corrected with upstream LLVM change
[`24d7f8c` (svn178240)](https://github.com/llvm/llvm-project/commit/24d7f8c342833f99535d6f53729ac52b9d06b349),
without changing iterator categories, value types or object storage. GCC 9.5
and 4.9.4 both assume addressable range elements in the C++98 debug-vector
range-insertion check. LazyValueInfo and LoopInfo therefore append CFG
successors/predecessors with individual `push_back` calls, preserving order and
duplicates while keeping
all debug/expensive checks enabled. The installed SDK checks the iterator
traits and traversal, and the installed optimizer runs a pinned upstream
jump-threading case with its original FileCheck assertions and a nested-loop
analysis case retaining the original depth/header/latch/exiting assertion.

The LLVM 3.0 IR dialect is the source-era prerequisite for GHC 7.4.2's LLVM
backend: old typed-pointer loads and GHC calling convention 10 need the
matching optimizer/code generator. Core LLVM is independently useful and its
other supported interfaces remain present.

| Interface | Selection |
|---|---|
| Targets | All fifteen upstream components: Alpha, ARM, Blackfin, CBackend, CellSPU, CppBackend, Mips, MBlaze, MSP430, PowerPC, PTX, Sparc, SystemZ, X86 and XCore |
| Libraries | Component static archives, shared `libLLVM-3.0.so`, `libLTO.so` and `LLVMgold.so` |
| Code execution | Native X86 JIT, interpreter and declared libffi external calls |
| Native SDK | C/C++ headers, original `llvm-config`, target assemblers/disassemblers and original tools; native TableGen/FileCheck utilities retained |
| Runtime profile | Threads, pthreads, PIC, exceptions, RTTI, assertions and expensive checks |
| Optional compiler profiles | Profiling instrumentation and debug symbols remain selectable; requested debug symbols are retained rather than stripped afterward |
| Documentation | Authored HTML, generated POD HTML/man pages and Doxygen HTML |
| Optional extensions | Declared providers enable OCaml, Graphviz, Groff, udis86 and OProfile where compatible |

Only libffi and the matching C++ runtime are required native libraries in this
era. There is no LLVM 3.0 core zlib, libxml2, ncurses or libedit probe to justify
copying those modern dependencies. The declared Binutils provider contributes
`plugin-api.h` for the real linker-plugin interface. Python 2.7.18 and Perl are
real source-built providers for the historical scripts and build utilities.
The original `llvm-config` is Perl, intrinsically relocatable through its
executable directory, and exports component flags using its original 3.0 CLI.
It has no later `--system-libs` or `--link-shared` option.

The original linker plugin uses a generated filename after disposing the code
generator that owns its string. It now copies that name before disposal, as in
[upstream LLVM 3.4](https://github.com/llvm/llvm-project/blob/llvmorg-3.4.0/llvm/tools/gold/gold-plugin.cpp).
The declared Binutils 2.42 callback copies its filename argument synchronously;
the plugin's cleanup list also owns a copy. Code-generation failure returns
before using an uninitialized name. The installed linker-plugin check retains
real bitcode-to-native execution and checks temporary-object cleanup.

The original Makefile's `REQUIRES_EH=1` and `REQUIRES_RTTI=1` select exceptions
and RTTI throughout this build. The LLVM flags do not silently override that
selection with `-fno-exceptions` or `-fno-rtti`. Compilation and installation use
`NIX_BUILD_CORES`. The Doxygen tarball target now directly depends on generation;
parallel Make cannot archive an unfinished documentation directory.
GNU tar and gzip are declared for configure, build and installation, with their
absolute paths bound to `TAR` and `GZIPBIN`. LLVM's configure otherwise silently
falls back to `gtar` when tar is absent. Installed checks decompress both HTML
and Doxygen archives and verify their real contents alongside the installed pages.
Installation preserves nested Doxygen HTML, search and asset directories under
`docs/llvm/html/doxygen`, including `index.html` and `doxygen.css`, while retaining
the generated tarball separately. Bounded Make fixtures exercise generation
ordering with two jobs, nested assets and both PS dependency selections.

Compilation, actual installation and source/provenance collection precede the
artifact split. The final tree reuses that artifact, relocates typed native
ELF/archive/text prefixes, binds the selected Perl interpreter, repairs runtime
paths and checks installed payloads. Raw configure evidence stays unmodified
in the artifact; final operational source/object roots are labeled by their
installed layout. Authored source and cross-target binary test fixtures remain
intact as data and do not enter host-ELF relocation. The normal focused checks
use installed interfaces, an old-IR/GHC ABI pipeline and real static/shared
C-API consumers. The original complete `check-all` command remains an explicit
opt-in regression action; normal compilation does not execute it.

The following supported integrations remain outstanding on their owning issues:

| Prerequisite | Scope |
|---|---|
| [#588](https://github.com/trayanr/tvp/issues/588) OCaml | Compatible ocamlc/ocamldep, optional native ocamlopt and ocamldoc for the authored bindings |
| [#589](https://github.com/trayanr/tvp/issues/589) Groff | PostScript command manuals; HTML and man pages remain enabled |
| [#590](https://github.com/trayanr/tvp/issues/590) ordinary Graphviz | DOT graphs and declared viewer interfaces; no private compiler-harness provider is borrowed |
| [#591](https://github.com/trayanr/tvp/issues/591) udis86 | Optional external x86 disassembler extension |
| [#592](https://github.com/trayanr/tvp/issues/592) OProfile | Optional libopagent registration of JIT-generated code |

Without a public Graphviz provider, Doxygen runs with `HAVE_DOT=NO`; otherwise
its `DOT_PATH` binds the actual provider directory. The old configure substituted
a binary where Doxygen expects a directory. Without Groff, the narrow
`ENABLE_PS_DOCS=0` selection omits only PS prerequisites and installation; no
successful placeholder PS output is produced. Doxygen's upstream configuration
already selects `GENERATE_LATEX=NO`; full TeX tooling remains tracked by #516.

The original alternative CMake build does not implement documentation
installation. Its installed package configuration is generated from a real
CMake library-dependency graph that the Autoconf build does not produce.
Authored CMake sources remain available; native installed CMake package exports
remain an explicit LLVM [#305](https://github.com/trayanr/tvp/issues/305)
integration rather than an invented empty configuration.
Clang, LLDB and Polly are separate source projects absent from this core
archive; no modern monorepo or LLD presence is assumed. The LLVM family issue
remains open. Source review and syntax checks do not certify a successful
compiler build or installed runtime behavior.
