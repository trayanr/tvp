# ShellCheck

| Release | Build and installed interfaces |
| --- | --- |
| 0.10.0 | Official static Linux x86_64 CLI, README and GPL license. TVP's shell-wrapper checks select `shellcheck_0_10` explicitly as a bootstrap tool. |
| 0.12.0 | Source-built CLI and Haskell library, with README, changelog, license and `shellcheck(1)`. The `development` profile also installs the `shellcheck-dev` CLI and exposes `ShellCheck.Debug`. |

Use `packages.shellcheck_0_12_0` in the TVP package set for the standard
profile and `packages.shellcheck_0_12_0.variants.development` for the development
profile. Each profile registers the library and its dependencies in
`lib/package.conf.d`. Consumers use the matching TVP GHC 9.14.2 compiler with
`-package-db PATH/lib/package.conf.d -package ShellCheck`.

The 0.12.0 builder uses the official Hackage source distribution, a pinned plan
of Hackage source archives and Cabal metadata, and the Cabal library bundled
with GHC. The plan records the secure Hackage index state and covers the library
and both executables. The two profiles resolve the same 43 external libraries
using Cabal 3.18.2.0 with TVP GHC 9.14.2. Upstream's
`dev-mode` flag adds a module and executable with the same external dependencies.
The build uses a private package database and compiles offline. The man page
comes from the official 0.12.0 release archive as a documentation input.

All seven production formatters and the sh, bash, dash, ksh and BusyBox sh
dialects are available in both source-built profiles. Optional analyses remain
selectable through ShellCheck's options and directives. The 0.12.0 CLI supports
file lists, the local/full/none extended-analysis modes, and built-in EditorConfig
parsing. The installed checks exercise diagnostics, JSON1 fixes, rcfiles and
source lookup, the `require-double-equals` optional check, and a compiled
consumer of the registered library. The development checks also exercise AST
output from the installed tool and the `ShellCheck.Debug` library module.
