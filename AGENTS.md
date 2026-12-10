# Repository guidance

Follow [TESTING.md](TESTING.md): use a few focused package smoke checks by default,
reuse valid artifacts/results, and run full upstream or catalogue suites only
when the user explicitly requests them. Do not interpret a request to repair,
validate, review or merge as permission for a full regression run.

## Haskell integration

Keep the remaining source Haskell bootstrap and its directly required provider
repairs together on [PR #548](https://github.com/trayanr/tvp/pull/548). Keep that
PR in draft until the end-to-end source path through native GHC, Cabal and the
pinned dependencies needed by ShellCheck 0.12.0, including its development
profile, passes its focused installed checks and required CI.

Do not merge intermediate Haskell stages or prerequisite repairs into master.
This integration requirement overrides the generic package-queue permission to
merge compatible prerequisite subsets. Passing one construction stage is an
intermediate result, not completion of the integration.

During development, PR #548 compares against the frozen review branch
`review/haskell-after-shellcheck` at
`81ac60fc60706aa4578437225c85b4012d6a3693`, immediately after ShellCheck was
merged. Never merge into or advance that review branch. Before final landing,
retarget the PR to current master, incorporate any master changes, and require
fresh CI and signed output evidence for that exact head and master base.

Prefer pinned upstream build procedures and compatible supplied interfaces over
TVP-specific Python source rewriting or handwritten boot-interface generation.
Remove unnecessary custom transformations while retaining real declared
providers, source provenance and existing behavioral assertions.
