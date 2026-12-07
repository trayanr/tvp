# ShellCheck

This family installs the official static Linux x86_64 production release. The
executable remains byte-identical to the pinned archive in both production
stages. Its ELF64 x86-64 ET_EXEC validation rejects an interpreter or dynamic
segment, so no host library or shell interpreter is borrowed to run the analyzer.
Analyzed scripts are parsed rather than executed.

| Source era | Official release contents | Installed coverage |
| --- | --- | --- |
| 0.10.0 | Executable, GPL license and README | All three files; the previously omitted README is restored. |
| 0.12.0 | Executable, GPL license, expanded README and rendered man page | All four files, including `share/man/man1/shellcheck.1`. |

The complete unpack/install procedure fits both releases. A release-specific
source-layout input selects the newly shipped man page. All documentation is
installed before the artifact split; finalization copies the artifact and
verifies the static ELF without modifying its bytes.

All production analysis/check modules and seven formatters are unconditional
upstream Cabal modules: tty, GCC, JSON, JSON1, Checkstyle, diff and quiet. The
official binary retains the sh, bash, dash, ksh and busybox dialects, external
source lookup, rcfiles, directives, optional-check selection, severity/code
filters and color controls. Optional analyses remain selected at runtime by
upstream defaults, flags or directives; a build feature was not removed.

Version 0.12.0 adds file-list input, local/full/none extended-analysis modes,
built-in EditorConfig parsing and optional SC2338 (`require-double-equals`). No
external EditorConfig executable/library or shell runtime is needed. Small
installed checks cover diagnostics, JSON1 fixes applied through diff output,
rcfile/source-path behavior and the new EditorConfig/file-list/analysis-mode
interface. The payload check compares every upstream file and exact installed
membership in both stages. These are smoke checks, not upstream regressions.

## Outstanding development profile

ShellCheck 0.12.0 introduces the Cabal `dev-mode` flag, default false. It exposes
`ShellCheck.Debug` and adds the separate `shellcheck-dev` AST-debug executable;
the production CLI and formatters remain unchanged. The official release does
not include this source-development tool. A separately selectable source-built
development profile remains outstanding on [issue #473](https://github.com/trayanr/tvp/issues/473).

TVP has no GHC/Cabal provider or pinned Haskell source-dependency graph. The
smallest compiler prerequisite is tracked in [issue #491](https://github.com/trayanr/tvp/issues/491);
the existing `shellcheck-from-source` bootstrap requirement remains explicit in
package provenance. The source lists its tested compiler versions and complete
dependency bounds; the official Linux builder currently uses GHC 9.10.3. No
Nixpkgs Haskell closure or floating Hackage dependency is substituted.

The compatible static release can be validated independently. Keep #473 open
for the missing 0.12.0 development profile, and defer that remainder after the
landed production update is validated on master. This package remains an
explicit binary bootstrap input rather than a source-built Haskell toolchain.
