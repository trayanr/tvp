"""Bounded text view of the intended native build dependency graph."""

from collections import defaultdict


def names(paths):
    """Keep recipe names readable without merging different derivations."""
    groups = defaultdict(list)
    for path in sorted(set(paths)):
        leaf = path.rsplit('/', 1)[-1]
        name = leaf[33:] if len(leaf) > 33 and leaf[32] == '-' else leaf
        groups[name.removesuffix('.drv')].append(path)
    result = {}
    for name, members in groups.items():
        if len(members) == 1:
            result[members[0]] = name
            continue
        hashes = {path: path.rsplit('/', 1)[-1][:32] for path in members}
        length = 8
        while length < 32 and len({value[:length] for value in hashes.values()}) < len(members):
            length += 1
        result.update({path: f'{name} [{value[:length]}]' for path, value in hashes.items()})
    return result


def diagnostic_text(diagnostic, labels):
    kind = diagnostic.get('kind', 'unknown diagnostic')
    if kind == 'cycle':
        return f"cycle: {len(diagnostic.get('nodes', []))} derivations participate"
    parts = []
    for key in ('root', 'parent', 'drv', 'output', 'returnCode', 'message'):
        if diagnostic.get(key) is not None:
            value = diagnostic[key]
            parts.append(f'{key}={labels.get(value, value)}')
    reason = (diagnostic.get('status') or {}).get('reason')
    if reason:
        parts.append(str(reason))
    stderr = diagnostic.get('stderr')
    if stderr:
        lines = stderr.strip().splitlines()
        if lines:
            parts.append(lines[0] + (' (more detail in --json)' if len(lines) > 1 else ''))
    return kind + (': ' + '; '.join(parts) if parts else '')


def print_tree(result, max_depth=2):
    """Print roots and native build inputs; root depth is zero, shared nodes stay distinct."""
    if type(max_depth) is not int or max_depth < 0:
        raise ValueError('Tree depth must be a nonnegative integer')
    nodes = result['nodes']
    roots = result['roots']
    paths = set(nodes)
    paths.update(row['drv'] for row in roots.values() if row.get('drv'))
    paths.update(child for node in nodes.values() for child in node['inputDrvs'])
    labels = names(paths)
    summary = result['summary']
    print(f"Build dependency tree ({result['state']}): "
          f"{summary['derivations']} derivations, {summary['derivationEdges']} build edges, "
          f"{summary['sourceInputs']} source/metadata inputs")
    print('This is a build graph, not the installed runtime closure. Repeated dependencies are marked (shared).')
    print(f'Depth limit: {max_depth}; source/metadata files are counted separately, not expanded below.')
    seen_depth = {}
    for root, row in sorted(roots.items()):
        drv = row['drv']
        if drv is None:
            status = row.get('status') or {}
            print(f"\n{root} (excluded: {status.get('reason') or status.get('level', 'unavailable')})")
            continue
        print()
        # Exit frames keep cycle detection bounded to the current branch. A
        # node first visited at the depth limit may expand on a shallower visit.
        active = set()
        stack = [(drv, 0, '', '', False)]
        while stack:
            current, depth, prefix, connector, exiting = stack.pop()
            if exiting:
                active.remove(current)
                continue
            text = f'{root}: {labels[current]}' if depth == 0 else labels[current]
            if current in active:
                print(prefix + connector + text + ' (cycle)')
                continue
            if current in seen_depth and seen_depth[current] <= depth:
                print(prefix + connector + text + ' (shared)')
                continue
            seen_depth[current] = depth
            node = nodes.get(current)
            if node is None:
                print(prefix + connector + text + ' (recipe unavailable)')
                continue
            children = sorted(node['inputDrvs'], key=lambda path: (labels[path], path))
            suffix = ''
            if depth == max_depth and children:
                suffix = f' ({len(children)} direct dependencies hidden; depth limit)'
            print(prefix + connector + text + suffix)
            if depth >= max_depth or not children:
                continue
            active.add(current)
            stack.append((current, depth, prefix, connector, True))
            child_prefix = prefix + ('    ' if connector == '└── ' else '│   ' if connector else '')
            for index in range(len(children) - 1, -1, -1):
                child_connector = '└── ' if index == len(children) - 1 else '├── '
                stack.append((children[index], depth + 1, child_prefix, child_connector, False))
    diagnostics = result.get('diagnostics', [])
    if diagnostics:
        print(f'\nIncomplete graph: {len(diagnostics)} diagnostics')
        for diagnostic in diagnostics[:10]:
            print('  ' + diagnostic_text(diagnostic, labels))
        if len(diagnostics) > 10:
            print(f'  {len(diagnostics) - 10} more diagnostics; use --json for all details')
    print('\nUse --depth N for more levels; replace --tree with --recursive --json for complete data.')
