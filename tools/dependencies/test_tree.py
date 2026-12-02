"""Readable graph contracts: shared inputs, bounded expansion and partial data."""

from contextlib import redirect_stdout
import io
import unittest

import tree


def path(name, digit='0'):
    return '/nix/store/' + digit * 32 + '-' + name + '.drv'


def graph(edges, roots=None, diagnostics=()):
    nodes = {drv: {'inputDrvs': dict.fromkeys(children)} for drv, children in edges.items()}
    return {
        'state': 'partial' if diagnostics else 'complete',
        'nodes': nodes,
        'roots': roots or {'packages.a': {'drv': next(iter(edges))}},
        'sources': {'/nix/store/source': {}},
        'summary': {'derivations': len(nodes), 'derivationEdges': sum(len(v) for v in edges.values()),
                    'sourceInputs': 1},
        'diagnostics': list(diagnostics),
    }


def output(result, depth=2):
    stream = io.StringIO()
    with redirect_stdout(stream):
        tree.print_tree(result, depth)
    return stream.getvalue()


class TreeTests(unittest.TestCase):
    def test_diamond_is_readable_and_shared_nodes_do_not_expand_twice(self):
        a, b, c, d, e = map(path, 'abcde')
        result = graph({a: [c, b], b: [d], c: [d], d: [e], e: []})
        text = output(result, 3)
        self.assertIn('5 derivations, 5 build edges, 1 source/metadata inputs', text)
        self.assertIn('build graph, not the installed runtime closure', text)
        self.assertIn('packages.a: a\n├── b\n│   └── d\n│       └── e\n└── c\n    └── d (shared)', text)
        self.assertEqual(text.count('└── e'), 1)
        self.assertNotIn('/nix/store/', text)

    def test_depth_limit_counts_hidden_direct_edges_and_keeps_complete_summary(self):
        a, b, c, d, e = map(path, 'abcde')
        result = graph({a: [b], b: [c, d], c: [e], d: [], e: []})
        text = output(result, 1)
        self.assertIn('5 derivations', text)
        self.assertIn('└── b (2 direct dependencies hidden; depth limit)', text)
        self.assertNotIn('└── c', text)
        self.assertIn('packages.a: a (1 direct dependencies hidden; depth limit)', output(result, 0))

    def test_shallower_visit_expands_node_previously_seen_at_limit(self):
        a, b, c, d = map(path, 'abcd')
        result = graph({a: [b, c], b: [c], c: [d], d: []})
        text = output(result, 2)
        self.assertIn('c (1 direct dependencies hidden; depth limit)', text)
        self.assertIn('└── c\n    └── d', text)

    def test_root_aliases_share_the_native_node(self):
        a, b = map(path, 'ab')
        result = graph({a: [b], b: []}, {
            'tools.alias': {'drv': a}, 'packages.a': {'drv': a}})
        text = output(result)
        self.assertIn('packages.a: a\n└── b', text)
        self.assertIn('tools.alias: a (shared)', text)

    def test_same_recipe_names_are_disambiguated_only_when_needed(self):
        a, first, second = path('a'), path('python-3.12.5', '1'), path('python-3.12.5', '2')
        text = output(graph({a: [first, second], first: [], second: []}))
        self.assertIn('python-3.12.5 [11111111]', text)
        self.assertIn('python-3.12.5 [22222222]', text)
        self.assertNotIn('packages.a: a [', text)
        # Short hashes must also remain unambiguous when eight digits coincide.
        one = '/nix/store/' + '1' * 8 + '2' * 24 + '-same.drv'
        two = '/nix/store/' + '1' * 8 + '3' * 24 + '-same.drv'
        self.assertNotEqual(tree.names([one, two])[one], tree.names([one, two])[two])

    def test_cycles_and_broken_or_missing_roots_stay_visible(self):
        a, b = map(path, 'ab')
        result = graph({a: [b], b: [a]}, diagnostics=[{'kind': 'cycle', 'nodes': [a, b]}])
        text = output(result, 10)
        self.assertIn('(partial)', text)
        self.assertIn('└── a (cycle)', text)
        self.assertIn('cycle: 2 derivations participate', text)
        result['roots']['packages.broken'] = {'drv': None, 'status': {'reason': 'missing prerequisite'}}
        result['roots']['packages.missing'] = {'drv': path('missing')}
        text = output(result)
        self.assertIn('packages.broken (excluded: missing prerequisite)', text)
        self.assertIn('packages.missing: missing (recipe unavailable)', text)

    def test_order_is_stable_and_deep_graphs_do_not_recurse_in_python(self):
        chain = [path(f'node-{i:04d}') for i in range(1200)]
        edges = {drv: chain[i + 1:i + 2] for i, drv in enumerate(chain)}
        result = graph(edges)
        self.assertIn('node-1199', output(result, 1300))
        original = output(result)
        result['nodes'] = dict(reversed(list(result['nodes'].items())))
        self.assertEqual(original, output(result))

    def test_invalid_depth_is_rejected(self):
        for depth in (-1, None, True, 1.5):
            with self.assertRaisesRegex(ValueError, 'nonnegative integer'):
                output(graph({path('a'): []}), depth)


if __name__ == '__main__':
    unittest.main()
