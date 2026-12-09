{
  pkgs,
  tvp,
  ownedCLI,
  testDeps,
}:
let
  inherit (tvp) lib;
  old = "8519d0400a0369a8ddfafa18f98a1225e0fee6ea";
  new = "cfb871f11ca374c33ac500e692ce095548cb4a33";
  upstream = {
    type = "git-head";
    url = "./upstream";
    ref = "refs/heads/master";
    revisions."2026-05-17" = old;
  };
  cli = pkgs.callPackage ../../upstream.nix {
    inherit ownedCLI;
    inherit (testDeps) jq;
    python3 = tvp.packages.python_3;
    inherit (tvp.packages)
      coreutils
      curl
      git
      gnugrep
      gnused
      ;
    tvpLib = lib;
    phpCoverage.php-fixture = {
      kind = "bundled";
      rows = [
        {
          php = "8.2.35";
          release = "8.2.35";
          state = "gap";
          reason = "Not packaged";
          source = null;
        }
        {
          php = "8.5.12";
          release = "8.5.12";
          state = "packaged";
          reason = null;
          source = null;
        }
      ];
    };
    packages = {
      php-fixture_8_5_12 = {
        pname = "php-fixture";
        version = "8.5.12";
        tvp = { };
      };
      fixture_2026_05_17 = {
        pname = "fixture";
        version = "2026-05-17";
        tvp = {
          inherit upstream;
        };
      };
      unconfigured_2_0 = {
        pname = "unconfigured";
        version = "2.0";
        tvp.source.url = "https://example.invalid/unconfigured-2.0.tar.gz";
        tvp.upstreamDiscoveryException = "No public release index; tracked on #123.";
      };
    };
  };
  row = pkgs.writeText "git-head-fixture.json" (
    builtins.toJSON {
      inherit upstream;
      versions = [ "2026-05-17" ];
    }
  );
in
pkgs.runCommand "tvp-upstream-git-head-tests"
  {
    nativeBuildInputs = [
      testDeps.bash
      testDeps.coreutils
      testDeps.git
      testDeps.gnugrep
      testDeps.jq
    ];
  }
  ''
    set -euo pipefail
    source ${../git-head.sh}
    mkdir "$out"
    git init --bare upstream
    # Fixed commit objects avoid clocks, user config, signatures and live hosts.
    git --git-dir=upstream hash-object -w -t tree --stdin < /dev/null
    first=$(git --git-dir=upstream hash-object -w -t commit --stdin <<'EOF'
    tree 4b825dc642cb6eb9a060e54bf8d69288fbee4904
    author Fixture <fixture@example.invalid> 1 +0000
    committer Fixture <fixture@example.invalid> 1 +0000

    fixture one
    EOF
    ) || exit 1
    second=$(git --git-dir=upstream hash-object -w -t commit --stdin <<'EOF'
    tree 4b825dc642cb6eb9a060e54bf8d69288fbee4904
    author Fixture <fixture@example.invalid> 2 +0000
    committer Fixture <fixture@example.invalid> 2 +0000

    fixture two
    EOF
    ) || exit 1
    test "$first" = ${old}
    test "$second" = ${new}
    git --git-dir=upstream update-ref refs/heads/master "$first"
    row=$(cat ${row}) || exit 1
    upstream_git_head "$row" > "$out/packaged-head.json"
    jq -e --arg old "$first" '
      .remoteHead == $old and .headPackaged == true and .missingRevision == null and
      .packagedRevisions == [{version: "2026-05-17", revision: $old}]
    ' "$out/packaged-head.json"
    ${cli}/bin/tvp-upstream fixture > "$out/cli-packaged.log"
    grep -Fx 'fixture — upstream branch head comparison (history not enumerated)' "$out/cli-packaged.log"
    grep -Fx '  head packaged: true' "$out/cli-packaged.log"
    grep -Fx '  missing revision: none' "$out/cli-packaged.log"

    # Inventory includes unconfigured families without contacting their source.
    ${cli}/bin/tvp-upstream --list > "$out/cli-list.log"
    grep -Fx 'fixture — 1 packaged; discovery: git-head' "$out/cli-list.log"
    grep -Fx 'unconfigured — 1 packaged; discovery: not configured' "$out/cli-list.log"
    grep -Fx '  discovery exception: No public release index; tracked on #123.' "$out/cli-list.log"
    ${cli}/bin/tvp-upstream unconfigured > "$out/cli-unconfigured.log"
    grep -Fx 'unconfigured — release discovery not configured' "$out/cli-unconfigured.log"
    grep -Fx '  download: https://example.invalid/unconfigured-2.0.tar.gz' "$out/cli-unconfigured.log"
    grep -Fx '  missing versions: unknown' "$out/cli-unconfigured.log"
    grep -Fx '  discovery exception: No public release index; tracked on #123.' "$out/cli-unconfigured.log"

    ${cli}/bin/tvp-upstream --list php-fixture > "$out/cli-php.log"
    grep -F 'packaging gaps (1):' "$out/cli-php.log"
    ${cli}/bin/tvp-upstream --list --php 8.2 php-fixture > "$out/cli-php-filter.log"
    grep -F '8.2.35' "$out/cli-php-filter.log"
    if grep -F '8.5.12' "$out/cli-php-filter.log"; then exit 1; fi
    ${cli}/bin/tvp-upstream --list --php 8.2 > "$out/cli-php-all.log"
    grep -F 'php-fixture' "$out/cli-php-all.log"
    if grep -F 'unconfigured' "$out/cli-php-all.log"; then exit 1; fi
    if ${cli}/bin/tvp-upstream --php; then exit 1; fi
    if ${cli}/bin/tvp-upstream --list --php 9 php-fixture; then exit 1; fi
    if ${cli}/bin/tvp-upstream --list --php 8.2 fixture; then exit 1; fi
    TVP_PHP_COVERAGE_SCRIPT=${../php-coverage.py} ${tvp.packages.python_3}/bin/python3 -B ${./test_php_coverage.py}
    TVP_UPSTREAM_REPORT_SCRIPT=${../report.py} ${tvp.packages.python_3}/bin/python3 -B ${./test_report.py}

    # Bind metadata, manifest and the recorded result to the same source.
    # Nix itself is unavailable inside the test build sandbox.
    mkdir mock-nix
    cat > mock-nix/nix <<'EOF'
    #!${testDeps.bash}/bin/bash
    set -eu
    case "$*" in
      'flake metadata --json --no-write-lock-file fixture-ref')
        printf '%s\n' '{"path":"/nix/store/fixture-source", "url":"locked-ref", "revision":"${old}"}'
        ;;
      'flake prefetch --json locked-ref')
        printf '%s\n' '{"storePath":"/nix/store/fixture-source"}'
        ;;
      'eval --raw --impure --expr builtins.currentSystem')
        echo x86_64-linux
        ;;
      'eval --raw --offline --no-write-lock-file --option allow-import-from-derivation false path:/nix/store/fixture-source#legacyPackages.x86_64-linux.upstreamManifest')
        echo ${cli.manifest}
        ;;
      *)
        printf 'unexpected Nix invocation: %s\n' "$*" >&2
        exit 42
        ;;
    esac
    EOF
    chmod +x mock-nix/nix
    export PATH="$PWD/mock-nix:$PATH"
    ${cli}/bin/tvp-upstream --flake fixture-ref --json --list > "$out/cli-inventory.json"
    jq -e --arg old ${old} '
      .schemaVersion == 1 and .revision == $old and (.families | length) == 3
      and any(.families[]; .family == "fixture" and .discoveryStatus == "not-queried")
      and any(.families[]; .family == "unconfigured" and .discoveryStatus == "unconfigured"
        and .discoveryException == "No public release index; tracked on #123.")
    ' "$out/cli-inventory.json"

    git --git-dir=upstream update-ref refs/heads/master "$second"
    upstream_git_head "$row" > "$out/new-head.json"
    jq -e --arg new "$second" '
      .remoteHead == $new and .headPackaged == false and .missingRevision == $new
    ' "$out/new-head.json"
    ${cli}/bin/tvp-upstream fixture > "$out/cli-new.log"
    grep -Fx '  head packaged: false' "$out/cli-new.log"
    grep -Fx '  missing revision: ${new}' "$out/cli-new.log"
    ${cli}/bin/tvp-upstream --flake fixture-ref --json fixture > "$out/cli-new.json"
    jq -e --arg new ${new} '
      .families | length == 1 and .[0].discoveryStatus == "ok"
      and any(.[0].releases[]; .kind == "commit" and .version == $new and .status == "candidate")
    ' "$out/cli-new.json"
    # A date is a display label. Distinct snapshots remain exact revisions.
    both=$(jq --arg new "$second" '
      .versions += ["2026-05-18"] | .upstream.revisions["2026-05-18"] = $new
    ' <<< "$row") || exit 1
    upstream_git_head "$both" > "$out/two-snapshots.json"
    jq -e '.headPackaged and (.packagedRevisions | length == 2)' "$out/two-snapshots.json"

    reject() {
      local input=$1 label=$2
      if upstream_git_head "$input" > "$out/reject-$label.stdout" 2> "$out/reject-$label.stderr"; then
        echo "unexpected git-head success: $label" >&2
        exit 1
      fi
      test -s "$out/reject-$label.stderr"
    }
    cases=0
    for mutation in \
      'del(.upstream.revisions)' \
      '.upstream.revisions["2026-05-17"] = "8519d04"' \
      '.upstream.revisions["2026-05-17"] = "8519D0400A0369A8DDFAFA18F98A1225E0FEE6EA"' \
      '.upstream.revisions["2026-05-18"] = .upstream.revisions["2026-05-17"]' \
      '.upstream.revisions = {}' \
      '.upstream.revisions = []' \
      '.upstream.ref = "HEAD"' \
      '.upstream.ref = "refs/heads/*"' \
      '.upstream.ref = "refs/heads/missing"' \
      '.upstream.ref = "refs/heads/../bad"' \
      'del(.upstream.ref)' \
      '.upstream.url = "./does-not-exist"' \
      '.upstream.url = "-bad-option"' \
      '.upstream.normalise = "invalid-extra-field"' \
      '.versions = []'; do
      bad=$(jq "$mutation" <<< "$row") || exit 1
      reject "$bad" "case-$((++cases))"
    done

    # Exercise response validation as well as actual local-Git error paths.
    mkdir mock
    cat > mock/git <<'EOF'
    #!${testDeps.bash}/bin/bash
    if test "$1" = check-ref-format; then
      exec ${testDeps.git}/bin/git "$@"
    fi
    cat "$GIT_HEAD_RESPONSE"
    EOF
    chmod +x mock/git
    printf '%s\t%s\n' bad refs/heads/master > malformed
    GIT_HEAD_RESPONSE="$PWD/malformed" PATH="$PWD/mock:$PATH" reject "$row" bad-hash
    printf '%s\t%s\n' ${new} refs/heads/other > malformed
    GIT_HEAD_RESPONSE="$PWD/malformed" PATH="$PWD/mock:$PATH" reject "$row" wrong-ref
    printf '%s\t%s\n%s\t%s\n' ${old} refs/heads/master ${new} refs/heads/master > malformed
    GIT_HEAD_RESPONSE="$PWD/malformed" PATH="$PWD/mock:$PATH" reject "$row" multiple-refs
    : > malformed
    GIT_HEAD_RESPONSE="$PWD/malformed" PATH="$PWD/mock:$PATH" reject "$row" empty-response

    # The CLI itself must retain the failed/incomplete classification.
    git --git-dir=upstream update-ref -d refs/heads/master
    if ${cli}/bin/tvp-upstream fixture > "$out/cli-missing.log" 2>&1; then
      echo 'CLI incorrectly accepted a missing branch' >&2
      exit 1
    fi
    grep -F 'FAILED: commit head comparison failed' "$out/cli-missing.log"
    grep -F 'report above is incomplete' "$out/cli-missing.log"
    if ${cli}/bin/tvp-upstream --flake fixture-ref --json fixture > "$out/cli-error.json"; then
      echo 'structured report incorrectly accepted a missing branch' >&2
      exit 1
    fi
    jq -e '
      .families[0] | .discoveryStatus == "error" and .error == "commit head comparison failed"
      and all(.releases[]; .status == "packaged")
    ' "$out/cli-error.json"
    echo 'Local Git head, new revision, metadata, malformed response and failure fixtures passed.' > "$out/status"
  ''
