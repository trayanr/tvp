# Package sources and release discovery

Declare downloads and discovery together in the family's `source`. Hashes stay
in its version table. These descriptors are callable source factories; recipes
still receive the selected `src`, and discovery never runs during evaluation or
package builds.

For an archive directory:

```nix
source = tvp.lib.sources.directory {
  url = "https://curl.se/download/";
  archive = "curl-{version}.tar.gz";
};
```

The directory URL ends in `/`. The plain archive filename contains exactly one
`{version}` placeholder. The helper derives both the selected download URL and
the listing parser. Literal filename punctuation is escaped. Release policy is
explicit: add `discovery.include` when prereleases or particular eras should be
excluded. A discovery override can use another listing or parser; selecting a
different discovery type replaces the directory parser.

For downloads and releases hosted separately:

```nix
source = tvp.lib.sources.archive {
  url = version:
    "https://downloads.example.org/project-${version}.tar.xz";
  discovery = {
    type = "git-tags";
    url = "https://git.example.org/project.git";
    prefix = "v";
  };
};
```

`prefix` strips a declared Git tag prefix; use a `normalise` function for more
complex spellings. The discovery types are `directory-index`, `git-tags`,
`git-head`, `rubygems`, `json-index` and `android-repository`. Unknown discovery
remains representable, but a registered catalogue family must supply either
discovery or a nonblank `discoveryException` in its archive source. Explain the
verified limitation and link its tracking issue where applicable; lack of build
compatibility is not a reason to hide known releases. Discovery and an exception
cannot coexist. The `upstream-discovery` flake check rejects unexplained gaps.

An exception is reported by `upstream --list`, ordinary output and JSON as
unconfigured discovery with its reason. It never means there are no missing
versions. Low-level source factories can still omit discovery when they are not
registered package families. Live network checks remain outside evaluation and
package builds.

The default download factory is the existing `<nix/fetchurl.nix>` with exactly
the URL and version-table hash. A source needing other fetch arguments can
provide an explicit `fetch = { version, sha256 }: ...` factory alongside its URL
and discovery. This preserves existing fetch identities and behavior.

`tvp.lib.sources.fetchMirrors` downloads a pinned archive from an ordered list
of HTTPS URLs using TVP's bootstrap Python and a declared CA bundle. Keep the
archive name and hash when changing its fetcher so Nix can reuse the same source.

The family exports the resolved URL as `package.tvp.source` and its discovery as
`package.tvp.upstream`. An explicit definition-level source takes precedence over
the family source. Legacy function sources and `packageMeta.upstream` remain
readable during transition, but a descriptor's discovery must not also be
declared in `packageMeta.upstream`.

Structured release indexes describe their selection explicitly:

```nix
discovery = {
  type = "json-index";
  url = "https://example.org/releases.json";
  selector = ".releases[].version";
};
```

The jq selector emits release strings. JSON errors, wrong value types and failed
requests produce an incomplete-report error. Android's `android-repository`
adapter selects a `packagePrefix` from the official SDK XML index, retaining
stable Linux or universal archives and excluding preview revisions. Its default
`versionScheme = "revision"` preserves explicit revision components; `"platform"`
uses API level plus package revision, such as `37.2-r2`.

Feeds that publish only a subset of history declare a human-readable `scope`.
The CLI prints that limit, counts packaged versions within the queried listing,
and separately shows packaged versions absent from it. For an untagged source,
`git-head` compares the pinned revision with one explicit branch head and does
not claim to enumerate releases or commit history.

## Completion check for new or changed families

Before opening or merging the family PR, inspect `upstream --list` (or its
frozen manifest) for the actual family and query its declared feed. Verify that
packaged versions are represented, or explicitly describe the listing's scope
when a bundled/historical release is outside it. Check a newer published release
where one exists. A download URL and passing installed tests do not establish
release tracking. Keep construction-provider pins independent of discovered
updates; a new release still needs source, compatibility and installed checks.
