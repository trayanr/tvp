"""Inventory evaluated dependency choices without realizing package outputs."""

import argparse
from collections import Counter
import json
import os
from pathlib import Path
import subprocess
import sys


KINDS = ("latest", "major", "minor", "finer", "exact", "override", "variant", "foreign", "unknown")
SCOPES = ("ordinary", "public-variant", "construction", "broken", "composition", "artifact")


def stable(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"))


def selector_kind(edge):
    selection = edge.get("selection")
    if "selection" not in edge and edge.get("kind") == "foreign":
        return "foreign"
    if not isinstance(selection, dict):
        if (edge.get("resolved") or {}).get("origin") == "source-bootstrap":
            # An explicit source-built role supplies no catalogue selector intent.
            return "unknown"
        return "foreign" if (edge.get("resolved") or {}).get("tvp") is False else "unknown"
    kind = selection.get("kind")
    if kind not in KINDS:
        return "unknown"
    if kind not in ("foreign", "unknown") and not (
        isinstance(selection.get("namespace"), str) and isinstance(selection.get("selector"), str)
    ):
        return "unknown"
    return kind


def edge_key(edge):
    return edge.get("ownerScope", edge.get("scope")), edge.get("consumer"), edge.get("dependency")


def declaration_key(edge):
    """A shared definition is one decision, however many releases use it."""
    return stable([
        edge.get("scope"), edge.get("family"), edge.get("definition"),
        edge.get("dependency"), edge.get("selection"),
        (edge.get("resolved") or {}).get("output"), edge.get("reason"),
    ])


def counts(edges):
    by_kind = Counter(selector_kind(edge) for edge in edges)
    by_scope = Counter(edge.get("scope", "unknown") for edge in edges)
    declarations = {declaration_key(edge): edge for edge in edges}
    declarations_by_kind = Counter(selector_kind(edge) for edge in declarations.values())
    selectors = {
        stable([selection["namespace"], selection["selector"]])
        for edge in edges
        if isinstance((selection := edge.get("selection")), dict)
        and isinstance(selection.get("namespace"), str)
        and isinstance(selection.get("selector"), str)
    }
    families = {edge["resolved"]["family"] for edge in edges if (edge.get("resolved") or {}).get("family")}
    releases = {
        stable([resolved.get("family"), resolved["version"]])
        for edge in edges
        if (resolved := (edge.get("resolved") or {})).get("family") and resolved.get("version")
    }
    producers = {edge["resolved"]["drv"] for edge in edges if (edge.get("resolved") or {}).get("drv")}
    return {
        "expandedEdges": len(edges),
        "distinctDeclarationChoices": len(declarations),
        "requestedSelectors": len(selectors),
        "dependencyFamilies": len(families),
        "resolvedReleases": len(releases),
        "resolvedProducers": len(producers),
        "byKind": {kind: by_kind[kind] for kind in KINDS},
        "declarationsByKind": {kind: declarations_by_kind[kind] for kind in KINDS},
        "byScope": {scope: by_scope[scope] for scope in (*SCOPES, *sorted(set(by_scope) - set(SCOPES)))},
    }


def summarize(inventory):
    if inventory.get("schema") != 1 or not isinstance(inventory.get("edges"), list):
        raise ValueError("Expected dependency inventory schema 1 with an edges array")
    edges = inventory["edges"]
    seen = Counter(edge_key(edge) for edge in edges)
    duplicates = [
        {"scope": key[0], "consumer": key[1], "dependency": key[2], "occurrences": number}
        for key, number in seen.items() if number > 1
    ]
    support = inventory.get("support", [])
    support_inputs = [row for row in support if isinstance(row.get("resolved"), dict)
                      or row.get("role") == "derived-string"]
    support_kinds = Counter(selector_kind(row) for row in support_inputs)
    support_choices = {stable([
        row.get("scope"), row.get("family"), row.get("definition") or row.get("consumer"),
        row.get("dependency"), row.get("selection"),
        row.get("resolved", {}).get("drv") if isinstance(row.get("resolved"), dict) else None,
    ]) for row in support}
    return {
        "consumers": {
            "instances": len(inventory.get("consumers", [])),
            "byScope": {scope: sum(row.get("scope") == scope for row in inventory.get("consumers", []))
                        for scope in SCOPES},
            "withoutDeclaredDependencies": sum(not row.get("dependencies") and not row.get("testDependencies")
                                               for row in inventory.get("consumers", [])),
        },
        "support": {
            "expandedRoles": len(support),
            "distinctDefinitionRoles": len(support_choices),
            "selectionRoles": len(support_inputs),
            "inputSummary": counts(support_inputs),
            "byRole": dict(sorted(Counter(row.get("role", "repository-audit") for row in support).items())),
            "byKind": {kind: support_kinds[kind] for kind in KINDS},
            "unknownSelections": [row for row in support_inputs if selector_kind(row) == "unknown"],
            "resolvedReleases": len({stable([row["resolved"].get("family"), row["resolved"].get("version")])
                                     for row in support if isinstance(row.get("resolved"), dict)
                                     and row["resolved"].get("family") and row["resolved"].get("version")}),
            "resolvedProducers": len({row["resolved"]["drv"] for row in support
                                      if isinstance(row.get("resolved"), dict) and row["resolved"].get("drv")}),
            "derivationRoles": sum(bool((row.get("resolved") or {}).get("drv")) for row in support),
            "derivedStringRoles": sum(row.get("role") == "derived-string" for row in support),
            "nonDerivationTestInputs": sum(row.get("role") in ("test-input-value", "owned-test-input")
                                          and not (row.get("resolved") or {}).get("drv") for row in support),
            "nonDerivationHelpers": sum(row.get("resolved") is None for row in support),
        },
        "all": counts(edges),
        "scopes": {scope: counts([edge for edge in edges if edge.get("scope") == scope])
                   for scope in (*SCOPES, *sorted({e.get("scope", "unknown") for e in edges} - set(SCOPES)))},
        "supportDeclarations": len(inventory.get("support", [])),
        "duplicateEdges": duplicates,
        "unknownEdges": [
            {"scope": edge.get("scope"), "consumer": edge.get("consumer"),
             "dependency": edge.get("dependency"), "selection": edge.get("selection"),
             "details": edge.get("details", "No unambiguous evaluated selector intent")}
            for edge in edges if selector_kind(edge) == "unknown"
        ],
    }


def resolution(edge):
    # Saved schema 1 snapshots may omit unresolved identities or store null.
    return (edge or {}).get("resolved") or {}


def compare(before, after):
    def index(inventory):
        result = {}
        for edge in inventory["edges"]:
            key = edge_key(edge)
            if key in result:
                raise ValueError(f"Cannot compare duplicate dependency edge {key!r}")
            result[key] = edge
        return result

    old, new = index(before), index(after)
    changes = []
    for key in sorted(old.keys() | new.keys()):
        left, right = old.get(key), new.get(key)
        if left is None or right is None or (
            left.get("scope") != right.get("scope") or
            left.get("selection") != right.get("selection") or
            left.get("resolved") != right.get("resolved") or
            left.get("reason") != right.get("reason")
        ):
            changes.append({
                "scope": (right or left).get("scope"), "ownerScope": key[0],
                "consumer": key[1], "dependency": key[2],
                "change": "added" if left is None else "removed" if right is None else "changed",
                "before": left, "after": right,
                "resolvedChanged": left is None or right is None or left.get("resolved") != right.get("resolved"),
                "releaseChanged": left is None or right is None or any(
                    resolution(left).get(field) != resolution(right).get(field)
                    for field in ("family", "version")
                ),
            })
    return {
        "before": counts(before["edges"]), "after": counts(after["edges"]),
        "changedEdges": len(changes),
        "changedConsumers": len({(change["ownerScope"], change["consumer"]) for change in changes}),
        "distinctResolvedReleaseTransitions": len({stable([
            resolution(change["before"]).get("family"),
            resolution(change["before"]).get("version"),
            resolution(change["after"]).get("family"),
            resolution(change["after"]).get("version"),
        ]) for change in changes if change["releaseChanged"]}),
        "changedResolvedIdentityEdges": sum(change["resolvedChanged"] for change in changes),
        "changedResolvedReleaseEdges": sum(change["releaseChanged"] for change in changes),
        "changes": changes,
    }


def snapshot(flake, system):
    metadata = json.loads(subprocess.check_output(
        ["nix", "flake", "metadata", "--json", "--no-write-lock-file", flake], text=True
    ))
    source = metadata.get("path")
    if not isinstance(source, str) or not source.startswith("/nix/store/"):
        raise ValueError("Nix did not return an immutable store source for --flake")
    # Nix can resolve a locked tree without materializing its store path.
    if not Path(source).is_dir():
        locked_ref = metadata.get("url")
        if not isinstance(locked_ref, str) or not locked_ref:
            raise ValueError("Missing locked URL for the resolved flake")
        result = json.loads(subprocess.check_output(
            ["nix", "flake", "prefetch", "--json", locked_ref], text=True
        ))
        if result.get("storePath") != source:
            raise ValueError("Prefetched source differs from the resolved flake")
    return {
        "requestedFlake": flake, "flake": "path:" + source, "system": system,
        "locked": metadata.get("locked"), "revision": metadata.get("revision"),
        "fingerprint": metadata.get("fingerprint"),
    }


def evaluate(flake, system):
    frozen = snapshot(flake, system)
    inventory = json.loads(subprocess.check_output(
        ["nix", "eval", "--json", "--offline", "--no-write-lock-file",
         "--option", "allow-import-from-derivation", "false",
         frozen["flake"] + "#legacyPackages." + system + ".dependencyInventory"], text=True
    ))
    inventory["snapshot"] = frozen
    return inventory


def filtered(edges, args):
    return [edge for edge in edges
            if (not args.kind or selector_kind(edge) in args.kind)
            and (not args.scope or edge.get("scope") in args.scope)
            and (not args.family or edge.get("family") in args.family
                 or (edge.get("resolved") or {}).get("family") in args.family)
            and (not args.exceptions or edge.get("reason")
                 or isinstance(edge.get("selection"), dict) and edge["selection"].get("reason"))]


def print_human(inventory, args):
    edges = filtered(inventory["edges"], args)
    summary = counts(edges)
    print(f"{summary['expandedEdges']} release dependency edges; "
          f"{summary['distinctDeclarationChoices']} distinct definition/dependency choices")
    print(f"{summary['requestedSelectors']} requested namespace/selectors; "
          f"{summary['dependencyFamilies']} dependency families; "
          f"{summary['resolvedReleases']} resolved releases; "
          f"{summary['resolvedProducers']} resolved producers")
    print("Kind          edges  choices")
    for kind in KINDS:
        print(f"{kind:12} {summary['byKind'][kind]:6} {summary['declarationsByKind'][kind]:8}")
    print("Scopes: " + ", ".join(f"{scope} {number}" for scope, number in summary["byScope"].items()))
    broken = [row for row in inventory.get("consumers", []) if row.get("scope") == "broken"]
    print(f"{len(broken)} declared-broken releases (inventoried without realization)")
    support_summary = inventory["summary"]["support"]
    print(f"Infrastructure: {support_summary['selectionRoles']} package/file inputs; "
          f"{support_summary['nonDerivationHelpers']} non-derivation helpers")
    if support_summary["unknownSelections"]:
        print(f"Infrastructure selectors unavailable: {len(support_summary['unknownSelections'])} "
              "(identities and context remain in JSON support details)")
    duplicates = inventory["summary"]["duplicateEdges"]
    if duplicates:
        print(f"Duplicate edge keys: {len(duplicates)} (all occurrences included)")
    if args.details:
        for edge in edges:
            selection = edge.get("selection")
            request = (f"{selection.get('namespace')}.{selection.get('selector')}"
                       if isinstance(selection, dict) else "unknown request")
            resolved = (edge.get("resolved") or {})
            print(f"{edge.get('scope')} {edge.get('consumer')} [{edge.get('definition')}] "
                  f"{edge.get('dependency')}: {selector_kind(edge)} {request} -> "
                  f"{resolved.get('family')} {resolved.get('version')} [{resolved.get('output')}]")
            reason = edge.get("reason") or (selection.get("reason") if isinstance(selection, dict) else None)
            if reason:
                print("  reason: " + (reason if isinstance(reason, str) else stable(reason)))
            if selector_kind(edge) == "unknown":
                print("  details: " + stable(edge.get("details", selection)))
    if args.details:
        support_inputs = [{**row, "resolved": row.get("resolved") or {}}
                          for row in inventory.get("support", [])
                          if isinstance(row.get("resolved"), dict) or row.get("role") == "derived-string"]
        for row in filtered(support_inputs, args):
            resolved = row["resolved"]
            print(f"support {row.get('scope')} {row.get('consumer')}.{row.get('dependency')}: "
                  f"{selector_kind(row)} {resolved.get('family')} {resolved.get('version')} "
                  f"{resolved.get('drv') or resolved.get('out')}")
            if row.get("details"):
                print("  details: " + stable(row["details"]))
            if resolved.get("context"):
                print("  producer context: " + stable(resolved["context"]))
    if args.details and not args.kind and (not args.scope or "broken" in args.scope):
        for owner in broken:
            if owner.get("dependencies") or owner.get("testDependencies"):
                continue
            if args.family and owner.get("family") not in args.family:
                continue
            print(f"broken {owner.get('consumer')}: no declared dependency choices; "
                  f"{(owner.get('status') or {}).get('reason', '')}")
    comparison = inventory.get("comparison")
    if comparison:
        print(f"Compared: {comparison['changedEdges']} changed edges; "
              f"{comparison['changedResolvedReleaseEdges']} edges with changed resolved releases; "
              f"{comparison['changedResolvedIdentityEdges']} edges with changed resolved identities")
        if args.details:
            for change in comparison["changes"]:
                if change["resolvedChanged"]:
                    before = resolution(change["before"])
                    after = resolution(change["after"])
                    print(f"  {change['scope']} {change['consumer']}.{change['dependency']}: "
                          f"{before.get('family')} {before.get('version')} {before.get('drv')} -> "
                          f"{after.get('family')} {after.get('version')} {after.get('drv')}")


def main(argv=None):
    parser = argparse.ArgumentParser(prog="tvp-dependencies", description=__doc__)
    parser.add_argument("package", nargs="?", help="Package to inspect, or a family with --by-builder")
    parser.add_argument("step", nargs="?", help="Name of the command to inspect with --steps")
    parser.add_argument("--steps", action="store_true", help="List ordered steps or show one command and its inputs")
    parser.add_argument("--by-builder", action="store_true", help="Group a family's releases by builder and show their direct dependencies")
    parser.add_argument("--files", action="store_true", help="List local final outputs, symlinks and propagated inputs for one package without building")
    parser.add_argument("--flake", default=".", help="Flake to snapshot once before evaluation (default: current directory)")
    parser.add_argument("--system", default=os.environ.get("TVP_DEPENDENCIES_SYSTEM", "x86_64-linux"))
    parser.add_argument("--json", action="store_true", help="Emit the selected report with snapshot provenance")
    parser.add_argument("--details", action="store_true", help="Show individual matching choices and reasons")
    parser.add_argument("--kind", action="append", choices=KINDS, help="Filter by selector kind; repeatable")
    parser.add_argument("--scope", action="append", help="Filter by inventory scope; repeatable")
    parser.add_argument("--family", action="append", help="Filter by consumer or dependency family; repeatable")
    parser.add_argument("--exceptions", action="store_true", help="Show choices with structured compatibility/pin reasons")
    parser.add_argument("--compare", type=Path, help="Compare against a previous --json snapshot")
    parser.add_argument("--recursive", action="store_true", help="Inventory intended native build inputs; default roots: @canonical")
    parser.add_argument("--tree", action="store_true", help="Show a readable dependency tree (implies --recursive)")
    parser.add_argument("--depth", type=int, default=None, help="Tree depth, starting at zero for roots (default: 2)")
    parser.add_argument("--root", action="append", help="Recursive root label or @group from --list-roots; repeatable")
    parser.add_argument("--list-roots", action="store_true", help="List recursive root catalogue and groups")
    parser.add_argument("--why", help="Explain a reachable store path in recursive mode")
    args = parser.parse_args(argv)
    if args.tree:
        args.recursive = True
    if args.depth is not None and (not args.tree or args.depth < 0):
        parser.error("--depth requires --tree and a nonnegative depth")
    if args.step and not args.steps:
        parser.error("a second argument requires --steps")
    if args.steps and (not args.package or args.files or args.by_builder or args.details or args.recursive):
        parser.error("--steps requires a package and an optional step name, with --flake, --system or --json")
    if args.files and (not args.package or args.by_builder or args.details or args.recursive):
        parser.error("--files requires one package and accepts only --flake, --system and --json")
    if args.by_builder and (not args.package or args.recursive):
        parser.error("--by-builder requires one family and does not support recursive queries")
    if args.package and args.recursive:
        args.root = (args.root or []) + ["packages." + args.package]
    if args.tree and (args.json or args.details or args.list_roots or args.why):
        parser.error("--tree cannot be combined with --json, --details, --list-roots or --why")
    if (args.root or args.list_roots or args.why) and not args.recursive:
        parser.error("--root, --list-roots and --why require --recursive")
    if args.recursive and (args.compare or args.kind or args.scope or args.family or args.exceptions):
        parser.error("--recursive does not support --compare/--kind/--scope/--family/--exceptions; select roots with --root")
    if args.list_roots and (args.root or args.why):
        parser.error("--list-roots cannot be combined with --root or --why")
    if args.package and not args.recursive and (args.compare or args.kind or args.scope or args.family or args.exceptions):
        parser.error("package queries do not support --compare/--kind/--scope/--family/--exceptions")
    try:
        if args.package and not args.recursive:
            import package_report
            return package_report.report(args, snapshot(args.flake, args.system))
        if args.recursive:
            import recursive
            # A focused build graph must not first expand all selector choices,
            # PHP pairs, checks, SDKs and unrelated package definitions.
            frozen = snapshot(args.flake, args.system)
            result = recursive.collect(frozen, args.root, args.why, args.list_roots)
            if args.json:
                print(json.dumps({"schema": 2, "snapshot": frozen, "recursive": result}, indent=2, sort_keys=True))
            elif args.tree:
                from tree import print_tree
                print_tree(result, max_depth=2 if args.depth is None else args.depth)
            else:
                recursive.print_human(result, args.details)
            return 1 if result["state"] == "partial" else 0
        inventory = evaluate(args.flake, args.system)
        inventory["summary"] = summarize(inventory)
        if args.compare:
            before = json.loads(args.compare.read_text())
            summarize(before)
            inventory["comparison"] = compare(before, inventory)
            def support_inventory(document):
                return {"edges": [{**row, "resolved": row.get("resolved") or {}}
                                  for row in document.get("support", [])
                                  if isinstance(row.get("resolved"), dict) or row.get("role") == "derived-string"]}
            inventory["supportComparison"] = compare(support_inventory(before), support_inventory(inventory))
        if args.json:
            if args.kind or args.scope or args.family or args.exceptions:
                inventory["filtered"] = filtered(inventory["edges"], args)
                inventory["filteredSummary"] = counts(inventory["filtered"])
                inventory["filteredSupport"] = filtered([
                    {**row, "resolved": row.get("resolved") or {}}
                    for row in inventory.get("support", [])
                    if isinstance(row.get("resolved"), dict) or row.get("role") == "derived-string"
                ], args)
                inventory["filteredSupportSummary"] = counts(inventory["filteredSupport"])
            print(json.dumps(inventory, indent=2, sort_keys=True))
        else:
            print_human(inventory, args)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        print(f"tvp-dependencies: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
