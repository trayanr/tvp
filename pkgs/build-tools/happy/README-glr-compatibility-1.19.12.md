
## Installed GHC GLR compatibility repair

CI535 built the complete native generator and passed ordinary/attribute suites,
including all four strict GHC8.8.4 parser comparisons. Its GHC GLR debug consumer
failed because the installed template returned Int# where Bool was required.

The original raw GLR template already has correct pre-/post-GHC7.8 primitive
comparison branches. However, gen-happy-sdist's first cpphs pass evaluates its
undefined __GLASGOW_HASKELL__ macro as zero, expands the old comparisons and loses
the target version choice. Original Hackage GHC templates have that same defect.
The ordinary GenericTemplate avoids it by emitting deferred CPP directives.

Finalization reuses that source-owned mechanism for the GLR template: preserve
the >=708 condition and all six comparison macro definitions until the actual
consumer compiler runs CPP. Both earlier Bool primops and newer Int# primops
retain their original branches; no construction-compiler version is hardcoded.
The forest, stack, equality, ordering and debug algorithms are unchanged.

The compiled artifact, its two authored generations and original13-template
agreement remain unchanged. After copying that artifact, apply the recorded
zero-offset/fuzz patch to a temporary copy of its pristine raw GLR source and
regenerate only GLR_Lib-ghc and GLR_Lib-ghc-debug with the declared cpphs1.20.9.
All portable and ordinary templates remain untouched. Preserve the pristine
installed source and original agreement evidence, and install a separate
compatibility manifest/patch showing the intended final template changes.

The automatic GLR suite retains its portable assertions and now compiles/runs
GHC tree, filtered, label and debug consumers. Ordinary fixed-point, source
comparison, pretty/typeclass/rank-n and attribute assertions remain enabled.
