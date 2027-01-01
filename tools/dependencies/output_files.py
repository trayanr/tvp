"""Inspect final package outputs already present in the local Nix store."""

import json
import os
from pathlib import Path
import stat

from recursive import path as store_path


def inspect_output(path):
    root = Path(store_path(path))
    files = []
    output = {"path": str(root), "available": False, "files": None, "propagatedBuildInputs": None}

    def visit(entry, info):
        # A symlink can point outside this output, including at the output root
        # or anywhere along nix-support/propagated-build-inputs.
        if stat.S_ISDIR(info.st_mode):
            for child in sorted(entry.iterdir()):
                visit(child, child.lstat())
            return
        relative = str(entry.relative_to(root))
        if stat.S_ISLNK(info.st_mode):
            files.append({"path": relative, "type": "symlink", "target": os.readlink(entry)})
        elif stat.S_ISREG(info.st_mode):
            files.append({"path": relative, "type": "file", "bytes": info.st_size})
            if relative == "nix-support/propagated-build-inputs":
                output["propagatedBuildInputs"] = entry.read_text().split()

    try:
        info = root.lstat()
    except FileNotFoundError:
        # Keep the expected path distinct from an installed, empty output.
        return output
    visit(root, info)
    output.update(available=True, files=files)
    return output


def print_human(package, outputs):
    print(f"{package['consumer']}  {package['pname']} {package['version']}")
    if package.get("builder"):
        print(f"  Builder: {package['builder']}  Definition: {package['definition']}")
    if not outputs:
        print("  No outputs: " + (package["status"].get("reason") or "unavailable"))
    for name, output in outputs.items():
        print(f"  {name}  {output['path']}")
        if not output["available"]:
            print("    Unavailable locally")
            continue
        for item in output["files"]:
            target = f" -> {item['target']}" if item["type"] == "symlink" else ""
            print(f"    {item['path']}{target}")
        for dependency in output["propagatedBuildInputs"] or []:
            print(f"    Propagated build input: {dependency}")


def report(package, snapshot, as_json):
    outputs = {name: inspect_output(path) for name, path in sorted(package["outputs"].items())}
    complete = bool(outputs) and all(output["available"] for output in outputs.values())
    if as_json:
        print(json.dumps({
            "schema": 1, "snapshot": snapshot, "package": package, "outputs": outputs,
            "state": "complete" if complete else "partial",
        }, indent=2, sort_keys=True))
    else:
        print_human(package, outputs)
    return 0 if complete else 1
