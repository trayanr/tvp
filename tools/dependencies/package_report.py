"""Report one selected package or all releases of one family."""

import json
from pathlib import Path

import recursive


def print_dependency(edge, details, suffix=""):
    selected = edge.get("selection") or {}
    resolved = edge.get("resolved") or {}
    request = selected.get("selector") if isinstance(selected, dict) else None
    target = " ".join(filter(None, [resolved.get("family"), resolved.get("version")]))
    if not resolved.get("family") and resolved.get("out"):
        target = Path(resolved["out"]).name.partition("-")[2] or resolved["out"]
    prefix = f"{request} -> " if request else ""
    print(f"    {edge['dependency']}: {prefix}{target or 'unresolved'}{suffix}")
    if edge.get("reason"):
        print(f"      {edge['reason']}")
    if details and resolved.get("out"):
        print(f"      {resolved['out']}")


def print_builder(rows):
    # Compare complete choices (including output paths and constraints) before
    # sharing a line. One builder can select multiple releases of the same input.
    choices = {}
    print("  Releases: " + ", ".join(row["version"] for row in rows))
    for row in rows:
        status = row["status"]
        if status["level"] != "ok":
            print(f"    {row['version']} {status['level']}: {status.get('reason', '')}")
        for edge in row["dependencies"]:
            key = json.dumps([edge.get(k) for k in (
                "dependency", "dependencyScope", "scope", "selection", "resolved", "reason",
            )], sort_keys=True)
            _, versions = choices.setdefault(key, (edge, []))
            versions.append(row["version"])
    for edge, versions in sorted(choices.values(), key=lambda pair: pair[0]["dependency"]):
        suffix = "" if len(versions) == len(rows) else "  [" + ", ".join(versions) + "]"
        print_dependency(edge, False, suffix)


def print_release(row, details):
    status = row["status"]
    print(f"  {row['consumer']}  (version {row['version']}, definition {row['definition']})")
    if status["level"] != "ok":
        print(f"    {status['level']}: {status.get('reason', '')}")
    if row.get("compiler"):
        print(f"    Compiler: {row['compiler']['name'] or row['compiler']['output']}")
    for edge in row["dependencies"]:
        print_dependency(edge, details)
    for role in ("runtime", "development"):
        if row.get(role):
            names = [p["name"] or p["output"] for p in row[role]]
            print(f"    {role.title()}: " + ", ".join(names))
    if row.get("options"):
        print("    Options: " + json.dumps(row["options"], sort_keys=True))
    if row.get("tests"):
        print("    Tests: " + ", ".join(row["tests"]))
    if details:
        for key in row.get("editableFeatures", []):
            value = json.dumps(row["buildFeatures"][key], sort_keys=True)
            print(f"    Editable: buildFeatures.{key} = {value}")
        for step in row.get("steps", []):
            suffix = "" if step["enabled"] else " (disabled)"
            print(f"    Step: {step['name']}{suffix}")
        for name, path in (row.get("artifact") or {}).items():
            print(f"    Artifact {name}: {path}")
        for name, path in row["outputs"].items():
            print(f"    Final {name}: {path}")


def report_steps(args, snapshot):
    steps = recursive.evaluate_selection(snapshot, "packageReport", {
        "name": args.package, "steps": True, "step": args.step,
    })
    if args.json:
        print(json.dumps({"schema": 1, "snapshot": snapshot, "package": args.package,
                          "steps": steps}, indent=2, sort_keys=True))
        return 0
    if not args.step:
        print("Compilation" if any(s["kind"] == "split" for s in steps) else "Build")
    number = 0
    for step in steps:
        if step["kind"] == "split":
            print(f"  {step['name']}  [cached artifact boundary]")
            if not args.step:
                print("Finalization")
            continue
        number += 1
        prefix = "" if args.step else f"  {number:02}  "
        suffix = "" if step["enabled"] else "  [disabled]"
        print(prefix + step["name"] + suffix)
        if "run" in step:
            print("  Working directory: " + step["cwd"])
            for field in ("tools", "libraries"):
                for value in step[field]:
                    print(f"  {field.title()}: {value}")
            for key, value in step["env"].items():
                print(f"  {key}={value}")
            print(step["run"].rstrip())
    return 0


def report(args, snapshot):
    if args.steps:
        return report_steps(args, snapshot)
    rows = recursive.evaluate_selection(snapshot, "packageReport", {
        "name": args.package, "byBuilder": args.by_builder, "files": args.files,
        "details": args.details or args.json,
    })
    if args.files:
        import output_files
        return output_files.report(rows, snapshot, args.json)

    groups = {}
    for row in rows:
        groups.setdefault(row["builder"] or "(unspecified builder)", []).append(row)
    if args.json:
        data = {"byBuilder": groups} if args.by_builder else {"package": rows[0]}
        print(json.dumps({"schema": 1, "snapshot": snapshot, **data}, indent=2, sort_keys=True))
    else:
        for builder, releases in groups.items():
            print(builder)
            if args.by_builder and not args.details:
                print_builder(releases)
            else:
                for row in releases:
                    print_release(row, args.details)
    return 0
