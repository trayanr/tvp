# Complete GHC Directory construction source profile

This package hosts the complete `System.Directory` module from GHC 6.2.2 and
the bundle's actual Haskell98 `Directory` re-export with MicroHs 0.17. It is the
filesystem/`ClockTime` prerequisite tracked on #543 for the genuine GHC source route on #491
and ShellCheck integration on #473. It is deliberately outside core MicroHs:
old-time itself needs MicroHs to build, so adding an old-time dependency to the
compiler would create a cycle.

The catalogue version is the verified GHC source-bundle version, not an
invented independently published directory release. Source URL:
`https://downloads.haskell.org/~ghc/6.2.2/ghc-6.2.2-src.tar.bz2`, SHA256
`a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852`.
Original selected source, POSIX reference modules/header/C helpers, licenses and
the exact Haskell98 wrapper remain reconstructable with recorded hashes.

## Full interface and native scope

| Interface | Complete behavior in this profile |
| --- | --- |
| Directories | createDirectory, removeDirectory, renameDirectory, getDirectoryContents including dot entries, dynamic getCurrentDirectory, setCurrentDirectory |
| Files | unlink-based removeFile and lstat-aware renameFile; neither substitutes libc remove or an open-based probe |
| Existence | stat-based doesFileExist (all non-directory objects) and doesDirectoryExist; no FIFO/device opening or symlink reclassification |
| Permissions | Complete four-field Permissions record, Eq/Ord/Read/Show, actual access(2) checks and owner-bit updates preserving other mode bits |
| Modification time | Actual stat result converted exactly to the declared old-time System.Time.ClockTime type; stat follows symlinks; signed preepoch and post-2038 seconds are retained |
| Errors and paths | Genuine native operations/errno, operation and path metadata, original Haskell98 IOError catch behavior, embedded-NUL rejection and native trailing-slash behavior |
| Traversal ownership | Native readdir entries are copied, freed after decoding under bracket, and directory streams close through the authored outer bracket on EOF or error |

All 13 actions and all Permissions fields/instances remain in the authored
source. There are no optional production flags or integrations omitted from
this selected native procedure. Its original modification-time contract has
second granularity (`TOD seconds 0`); it does not claim subsecond stat support
that this upstream module does not expose.

The private `TVP.GHC.Directory.Posix` module is generated from real declared C
headers. It supplies the filesystem boundary used by Directory, not a public
replacement for the full GHC `System.Posix.Internals` module, whose unrelated
terminal/signal/RTS dependencies remain native-GHC work. The native probe
requires GNU x86_64 LP64: signed native time_t equal to intptr_t, mode_t equal
to unsigned int, and measured stat sizes/offsets. No platform constants or
struct layout are guessed. Other architectures need independent qualification.

The port uses explicit `__MHS__` branches. It preserves the other compiler
branches and all original source documentation rather than fabricating a GHC
version or replacing the module with a narrow compatibility shim. It fixes the
owning unchecked-stat-before-mode-read in setPermissions, uses modern typed
IOError construction, exact Real CTime conversion, checked dynamic getcwd and
POSIX path semantics. The selected MicroHs allocation helpers must preserve
exception cleanup; their direct owner repair is separate from this module.

The complete GHC6.2.2 adaptation is a versioned source patch in `patches/`.
Original inputs are inventoried and copied before that patch is applied; the
small preparation helper then stages the patched files and records their hashes.
It performs no Haskell source rewriting. The resulting authored module,
Haskell98 wrapper, reconstruction inputs and inventory are byte-identical to
the previously qualified preparation procedure.

## Compiler backend inventory and outstanding work

| Authored backend | Status and exact prerequisite |
| --- | --- |
| MicroHs native construction | This complete-API GNU LP64 profile; actual source-built cpphs1.20.9, hsc2hs0.65, MicroHs0.17, old-time1.1.1.0 and old-locale1.0.0.7 providers |
| Native GHC/base | Original source branch is retained; an installed native GHC/base package registration needs the qualified compiler/runtime on #491 |
| Hugs | Original branch imports actual Hugs.Directory, which in turn imports System.Time and can share the declared old-time Hugs identity. However Sep2006 `src/dirprim.c:578–595` narrows successful native `st_mtime` through unchecked `mkInt`; the real 64-bit timestamp/range boundary needs an owning primitive repair and its own selectable Int32 qualification on #543/#493. It is not claimed as supported by this native profile |
| NHC | Original source branch retained; there is no declared qualified NHC compiler/base provider in TVP; this backend remains outside the construction profile on #491 |
| Standalone serialized external FFI | No handwritten foreign table or fake success. Proper arbitrary native-symbol package/runtime integration remains on #495 |

No additional binary seed is introduced. `bin/mhs-ghc-directory` compiles real
consumers through MicroHs's native makeFFI path using declared module paths,
headers and the directory/old-time static C archives. There is no dependency
on the interactive checkout or ambient Haskell package databases. Production
source generation, native compilation and installation precede the artifact
split; finalization copies and audits that owned artifact. Ordinary automatic
catalogue CI owns compilation and the focused installed checks. No full
upstream or extra catalogue execution is implied.
