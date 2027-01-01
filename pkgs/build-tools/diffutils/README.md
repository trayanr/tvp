# diffutils authoring

`default.nix` holds literal releases beside their complete root procedures, package dependencies and narrow source options. `tvp.lib.package` supplies the current construction base, helper tools and shared installed-test context. Earlier construction callers use the same family’s `instantiate` with explicit bases and dependencies; the public index does not import or export a parallel retained recipe.

For 3.12, the production artifact contains the installed files and configuration
evidence. The opt-in `upstream` leaf reuses the recipe's source preparation,
configuration and build steps in its own workspace before running the upstream
suite. The 3.10 builder retains its source-tree checkpoint and restores it for
upstream tests. Both releases use the installed assertions under `tests/`.
