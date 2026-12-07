{
  package,
  context,
  lib,
  ...
}:
let
  s = package.specification;
  tools = s.base.tools;
in
context.mkSuite {
  inherit package;
  tests = {
    version = {
      script = ''
        version_output=$(${package}/bin/shellcheck --version)
        while IFS= read -r line; do
          if [[ "$line" == 'version: '* ]]; then
            printf '%s\n' "''${line#version: }"
          fi
        done <<< "$version_output"
      '';
      expected = package.version;
    };
    lint = {
      script = ''
        printf '%s\n' '#!/bin/bash' 'printf "%s\n" "$1"' > valid.sh
        printf '%s\n' '#!/bin/bash' 'echo $1' > invalid.sh
        ${package}/bin/shellcheck valid.sh
        status=0
        report=$(${package}/bin/shellcheck --format=gcc invalid.sh) || status=$?
        [[ "$status" -eq 1 && "$report" == *'[SC2086]'* ]]
        printf '%s\n' 'SC2086'
      '';
      expected = "SC2086";
    };
    formats = {
      tools = [
        tools.python
        tools.patch
      ];
      script = ''
        printf '%s\n' '#!/bin/bash' 'echo $1' > invalid.sh
        status=0
        ${package}/bin/shellcheck --norc --include=SC2086 --format=json1 invalid.sh > report.json || status=$?
        test "$status" = 1
        ${tools.python}/bin/python3 -B - <<'PY'
        import json
        comments = json.load(open("report.json"))["comments"]
        diagnostic = next(c for c in comments if c["code"] == 2086)
        assert diagnostic["file"] == "invalid.sh" and diagnostic["line"] == 2
        assert any(r["replacement"] == '"' for r in diagnostic["fix"]["replacements"])
        PY
        status=0
        ${package}/bin/shellcheck --norc --include=SC2086 --format=diff --color=never invalid.sh > fix.diff || status=$?
        test "$status" = 1
        ${tools.patch}/bin/patch -p1 < fix.diff >&2
        ${package}/bin/shellcheck --norc invalid.sh
        printf formats-ok
      '';
      expected = "formats-ok";
    };
    sources = {
      script = ''
        mkdir includes
        printf '%s\n' '#!/bin/sh' '. shared.sh' 'printf "%s\n" "$tvp_value"' > external.sh
        printf '%s\n' 'tvp_value=ready' > includes/shared.sh
        printf '%s\n' 'external-sources=true' 'source-path=SCRIPTDIR/includes' > local.rc
        ${package}/bin/shellcheck --rcfile=local.rc --shell=sh external.sh
        printf sources-ok
      '';
      expected = "sources-ok";
    };
    payload = {
      tools = [ tools.python ];
      script = ''
        ${tools.python}/bin/python3 -B ${./tests/payload.py} ${s.src} ${package.artifact} ${package} ${package.version} ${
          lib.escapeShellArg (if s.sourceLayout.manualPage == null then "-" else s.sourceLayout.manualPage)
        }
      '';
      expected = "payload-preserved";
    };
  }
  // lib.optionalAttrs s.installedInterface.editorConfig {
    configuration = {
      tools = [ tools.python ];
      script = ''
        trap 'result=$?; if test "$result" -ne 0; then
          for report in enabled.json default.json optional.txt; do
            if test -f "$report"; then cat "$report" >&2; fi
          done
        fi; exit "$result"' EXIT
        printf '%s\n' '#!/bin/bash' '[[ "$1" = "$2" ]]' > modern.sh
        printf '%s\n' modern.sh > files
        printf '%s\n' 'root=true' '[*.sh]' 'shellcheck.enable=require-double-equals' > .editorconfig
        status=0
        ${package}/bin/shellcheck --files-from=files --extended-analysis=local --format=json1 --include=SC2338 > enabled.json || status=$?
        test "$status" = 1
        ${package}/bin/shellcheck --norc --format=json1 --include=SC2338 modern.sh > default.json
        ${tools.python}/bin/python3 -B - <<'PY'
        import json
        assert any(c["code"] == 2338 for c in json.load(open("enabled.json"))["comments"])
        assert json.load(open("default.json"))["comments"] == []
        PY
        ${package}/bin/shellcheck --list-optional > optional.txt
        ${tools.python}/bin/python3 -B - <<'PY'
        entries = []
        for line in open("optional.txt"):
            key, separator, value = line.partition(":")
            if separator and key == "name":
                entries.append({"name": value.strip()})
            elif separator and key == "id" and entries:
                entries[-1]["id"] = value.strip()
        assert any(e.get("name") == "require-double-equals" and e.get("id") == "SC2338" for e in entries)
        PY
        printf configuration-ok
      '';
      expected = "configuration-ok";
    };
  };
}
