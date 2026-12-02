`nix run .#dependencies` still reports declared selector choices. Its schema 1,
filters, comparison and default text are unchanged.

For a readable focused query:

```sh
tvp dependencies --tree nodejs_22_13_0
nix run .#dependencies -- --tree nodejs_22_13_0
nix run .#dependencies -- --tree nodejs_22_13_0 --depth 3
nix run .#dependencies -- --recursive nodejs_22_13_0 --json > node-graph.json
```

`tvp dependencies` forwards to this same tool, defaults to the immutable TVP
source providing the installed CLI, and requires no downstream flake or
lockfile. Pass `--flake` explicitly to query another TVP source. The standalone
`tvp-dependencies` / `.#dependencies` command retains its current-directory
default for repository work.

The package shorthand selects `packages.NAME`; `--tree` implies `--recursive`.
Root depth is zero and the default tree depth is two. Shared derivations are
marked rather than recursively duplicated; hidden direct edges are counted at
the depth limit. Equal recipe names with different identities receive short
hashes. Sources and metadata are counted separately from build derivations.
Use `--recursive --json` instead of `--tree` for the full selected graph, or
`--recursive --details` for the existing flat identity listing.

Focused queries snapshot the flake once and call `dependencyRootsFor` with the
selected labels **before** evaluating unrelated recipes. They do not evaluate
the full selector inventory, global ownership registry, unrelated tools/checks,
or other package families. Group requests intentionally evaluate their selected
scopes; `--list-roots` explicitly requests the full root registry.

Recursive JSON now has a schema **2** envelope with `snapshot` and `recursive`.
It omits the unrelated full selector inventory formerly embedded at the top
level. The nested native graph retains schema 1. Its `registrationScope` is
`selected-roots`: origin annotations cover selected definitions, and unqueried
global/borrowed classifications are omitted. An unclassified node does not
mean that it is foreign. Ordinary selector-inventory JSON remains schema 1;
request it separately without `--recursive` when needed.

Use `nix run .#dependencies -- --recursive --root packages.json-c_0_19` to
inventory the intended recipe's transitive native build inputs. Use
`--recursive --list-roots` for validated labels and groups. Repeat `--root` to
combine roots, for example `--root @tools --root @bases`. Without `--root`,
recursive mode selects all buildable canonical package registrations
(`@canonical`), including degraded packages. Variants, construction, bases,
compositions and repository checks are explicit groups. Declared-broken roots
retain their status/reason in the catalogue and JSON exclusions; requesting one
returns a partial report without evaluating its recipe or claiming a build.
Support inputs reached from any root remain in the graph even when unregistered.

`--recursive --json` returns a versioned `recursive` graph. Nodes use intended
`.drv` paths, with all selected root labels preserved,
selected output names, deferred output metadata, builder/system and source
inputs. A `.drv` referenced only by `inputs.srcs` remains a source artifact.
`--why /nix/store/…` explains a reachable derivation or source through a
deterministic shortest chain from a selected root. JSON's `witnesses` stores
parent pointers for one such chain per node; it does not enumerate every path
or every root reaching a shared node. `--details` lists derivation identities.

Recursive mode rejects `--compare`, `--kind`, `--scope`, `--family` and
`--exceptions`; those flags describe declaration choices, not native graph
selection. `--root`, `--why` and `--list-roots` require `--recursive`.
`--list-roots` cannot be combined with `--root` or `--why`.

The flake is snapshotted once. The selected export evaluates from that immutable
source with IFD disabled, offline and without lock writes. One batched host Nix
`derivation show --recursive --stdin` reads locally instantiated recipes;
outputs are never built or substituted by traversal. Protocol scope is Nix
2.34's version 4 derivation JSON. Unknown versions, unavailable recipes,
missing nodes, cycles, malformed metadata or unresolved dynamic input selectors
produce diagnostics, a partial state and exit 1. Unknown static CA output paths
remain unresolved rather than fabricated. Unknown origin alone is valid and
can occur in a complete graph. No full-mode truncation is applied.

The full registry distinguishes TVP definitions, substrate output controls and
explicitly matched external providers. Matches come from the pinned Nixpkgs
attributes and evaluated dependencies explicitly marked foreign.
Focused queries retain selected root registrations without evaluating this
global registry. Full output registrations annotate source/binary/mixed evidence without identifying
a different recipe as canonical. Unregistered nodes remain unclassified: names,
missing selector tags, installed-output derivers and signature issuers do not
establish origin. Native edges prove reachability, not which hooks executed or
which compatibility branches are unused. Evaluation-time libraries and external
host interfaces need not appear. This inventory supplies evidence for later
architecture work; it makes no independence or runtime-closure claim.
