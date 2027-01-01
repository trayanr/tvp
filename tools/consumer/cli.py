"""Inspect TVP selections in a downstream flake and preview input updates."""

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from report import diff, format_output_scope, inventory
from audit import SEVERITIES, audit, exit_status, format_audit


def parser():
    command_parser = argparse.ArgumentParser(prog="tvp", description=__doc__)
    commands = command_parser.add_subparsers(dest="command", required=True)
    commands.add_parser("dependencies", add_help=False,
                        help="inspect TVP package dependencies (forwards to tvp-dependencies)")
    commands.add_parser("steps", add_help=False,
                        help="read the build plan or inspect one named step")
    commands.add_parser("files", add_help=False,
                        help="list files in a TVP package's locally available outputs")
    used = commands.add_parser("used", help="show the selected TVP packages")
    compare = commands.add_parser("diff", help="compare two existing lockfiles")
    update = commands.add_parser("update", help="preview a TVP input update")
    security = commands.add_parser("audit", help="audit declared TVP packages with an experimental backend")

    for command in (used, compare, update, security):
        command.add_argument("--flake", type=Path, default=Path("."), help="local flake directory")
        command.add_argument("--attr", help="inspect exactly one output (default: discover supported outputs for this platform)")
        command.add_argument("--input", default="tvp", help="top-level TVP input name")
        command.add_argument("--impure", action="store_true", help="allow outputs to read environment variables and local paths")
        command.add_argument("--json", action="store_true", help="emit a machine-readable report")

    used.add_argument("--lock", type=Path, help="evaluate against an alternate lockfile")
    compare.add_argument("before", type=Path, help="baseline lockfile")
    compare.add_argument("after", nargs="?", type=Path, help="candidate (default: flake.lock)")
    update.add_argument("--preview", required=True, action="store_true", help="leave flake.lock untouched")
    security.add_argument("--backend", default="grype", choices=("grype", "osv"), help="scanner (default: grype; osv is available for comparison)")
    security.add_argument("--lock", type=Path, help="evaluate against an alternate lockfile")
    security.add_argument("--offline", action="store_true", help="use cached advisory data without updating it")
    security.add_argument("--cache-dir", type=Path, help="backend advisory cache directory")
    security.add_argument("--fail-on", choices=SEVERITIES[1:], help="exit 2 for advisory matches at or above this severity")
    security.add_argument("--require-coverage", action="store_true", help="exit 3 if declared TVP inventory coverage is incomplete")
    return command_parser


def read_inventory(args, lock, *, include_security=False):
    return inventory(args.flake, args.attr, lock.resolve(strict=True), args.input,
                     impure=args.impure, include_security=include_security,
                     system=os.environ.get("TVP_CONSUMER_SYSTEM", "x86_64-linux"))


def preview(args, current):
    with tempfile.TemporaryDirectory(prefix="tvp-update-") as directory:
        baseline = Path(directory) / "before.lock"
        candidate = Path(directory) / "after.lock"
        shutil.copyfile(current, baseline)
        before = read_inventory(args, baseline)
        subprocess.run(
            [
                "nix", "flake", "update",
                "--flake", str(args.flake),
                "--reference-lock-file", str(baseline),
                "--output-lock-file", str(candidate),
                *(["--impure"] if args.impure else []),
                "--", args.input,
            ],
            stdout=sys.stderr,
            check=True,
        )
        # Nix can omit writing the candidate if the lockfile has no changes.
        after = read_inventory(args, candidate if candidate.exists() else baseline)
        return diff(before, after)


def package_label(package):
    selector = package["selector"] or package["pname"]
    namespace = package["namespace"]
    if namespace and namespace != "packages":
        selector = f"{namespace}.{selector}"
    return selector


def input_label(source):
    locked = source["locked"]
    return locked.get("rev") or locked.get("narHash") or "unknown revision"


def format_report(args, result):
    scope = format_output_scope(result)
    lines = scope[:1]
    if args.command == "used":
        lines.append(f'{args.input}  {input_label(result["input"])}')
        lines.extend(scope[1:])
        if not result["packages"]:
            lines.append("No TVP selections found in the inspected scope.")
        for package in result["packages"]:
            lines.append(f'  {package_label(package)}  {package["version"]}')
            origins = sorted({usage["attribute"] for usage in package["usedBy"] if "attribute" in usage})
            if origins:
                lines.append("    Outputs: " + ", ".join(origins))
        return "\n".join(lines)

    before_rev = input_label(result["beforeInput"])
    after_rev = input_label(result["afterInput"])
    lines.append(f"{args.input}  {before_rev} → {after_rev}")
    lines.extend(scope[1:])
    for change in result.get("outputChanges", []):
        lines.append(f'  Output {change["change"]}: {change["attribute"]}')
    if not result["changes"]:
        lines.append("No changes to the observed TVP selections.")
    for entry in result["changes"]:
        before, after = entry["before"], entry["after"]
        if before is None:
            lines.append(f'  + {package_label(after)}  {after["version"]}')
        elif after is None:
            lines.append(f'  - {package_label(before)}  {before["version"]}')
        else:
            detail = ""
            if not entry["versionChanged"]:
                detail = " (derivation changed)" if entry["derivationChanged"] else " (selection changed)"
            lines.append(f'  {package_label(after)}  {before["version"]} → {after["version"]}{detail}')
        origins = sorted({usage["attribute"] for package in (before, after) if package
                          for usage in package["usedBy"] if "attribute" in usage})
        if origins:
            lines.append("    Outputs: " + ", ".join(origins))
    return "\n".join(lines)


def dependency_flake():
    # Installed alongside this entrypoint by the owned CLI definition.
    config = Path(__file__).with_name("dependencies.json")
    return json.loads(config.read_text())["flake"]


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    # Dependency queries target TVP itself, not a downstream flake's lockfile.
    # The owned launcher prepends the declared dependency CLI provider to PATH.
    if argv and argv[0] in ("dependencies", "files", "steps"):
        mode = [] if argv[0] == "dependencies" else ["--" + argv[0]]
        try:
            os.execvp("tvp-dependencies", ["tvp-dependencies", "--flake", dependency_flake(), *mode, *argv[1:]])
        except (OSError, ValueError, KeyError) as error:
            print(f"tvp: {argv[0]}: {error}", file=sys.stderr)
            return 1
        return 0
    args = parser().parse_args(argv)
    try:
        args.flake = args.flake.resolve(strict=True)
        if not (args.flake / "flake.nix").is_file():
            raise ValueError(f"no flake.nix in {args.flake}")
        current = args.flake / "flake.lock"
        if args.command == "used":
            result = read_inventory(args, args.lock or current)
        elif args.command == "diff":
            result = diff(
                read_inventory(args, args.before),
                read_inventory(args, args.after or current),
            )
        elif args.command == "audit":
            selected = read_inventory(args, args.lock or current, include_security=True)
            cache = args.cache_dir or Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "tvp" / "audit" / args.backend
            result = audit(selected, args.backend, offline=args.offline, cache_dir=cache)
        else:
            result = preview(args, current)
        if args.json:
            print(json.dumps(result, indent=2, sort_keys=True))
        elif args.command == "audit":
            print(format_audit(result))
        else:
            print(format_report(args, result))
        if args.command == "audit":
            return exit_status(result, fail_on=args.fail_on, require_coverage=args.require_coverage)
        return 0 if result.get("outputCoverage", {}).get("complete", True) else 1
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f"tvp: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
