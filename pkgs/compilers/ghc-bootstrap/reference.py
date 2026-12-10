"""Record the pinned bootstrap source inputs; never evaluate upstream Nix files."""
import argparse
import hashlib
import json
from pathlib import Path


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('root', type=Path)
parser.add_argument('--revision', required=True)
parser.add_argument('--archive-sha256', required=True)
parser.add_argument('--patch', action='append', required=True)
args = parser.parse_args()
root = args.root.resolve()
reference = root / 'bootstrap-reference'
patches = sorted((reference / 'ghc622/patches').glob('*.patch'))
assert len(patches) == 19, 'unexpected pinned GHC 6.2.2 patch series'
by_name = {patch.name: patch for patch in patches}
assert len(set(args.patch)) == len(args.patch), 'duplicate selected reference patch'
assert all(name in by_name for name in args.patch), 'unknown selected reference patch'
selected = [by_name[name] for name in args.patch]
superseded = {
    '0002-slit-boxed-string-literals.patch': 'Direct host-guarded literal/alias integration preserves native GHC branches.',
    '0004-binary-portable-serialisation.patch': 'The complete checked TVP byte-array/binary provider replaces the reference partial shim.',
    '0005-unique-portable-base62.patch': 'Direct provider integration keeps separate real MicroHs and native GHC representations.',
    '0006-uniqsupply-haskell-gensym.patch': 'Use the actual TVP mutable provider while retaining the native GHC branch.',
    '0009-drop-scc-annotations.patch': 'Normalize SCC syntax directly, retaining the already-qualified native pragma labels.',
    '0018-pprabsc-float-bit-casts.patch': 'Use the actual checked, explicitly sized TVP native bit reads.',
    '0019-simplmonad-portable-array-index.patch': 'Use the declared actual array provider with a preserved native GHC branch.',
    '0021-panic-drop-typeable-instance.patch': 'Select the actual MicroHs Typeable interface under its explicit host guard.',
    '0023-systools-ghc-version-guard.patch': 'Admit the declared MicroHs host without changing the native compiler guard.',
}
assert 'Copyright (c) 2026, Andrea Bedini' in (reference / 'LICENSE').read_text()
consumed = patches + [reference / 'LICENSE', reference / 'README.md',
                      reference / 'ghc622/README.md']
boot_interfaces = sorted((reference / 'ghc622/hsboot').glob('*.hs-boot'))
assert len(boot_interfaces) == 31, 'unexpected pinned static boot interface set'
facades = [reference / 'ghc622/shims-h98' / (name + '.hs')
           for name in ('Array', 'Char', 'Directory', 'Ix', 'List', 'Maybe', 'Monad', 'Ratio')]
facades += [reference / 'ghc622/shims' / (name + '.hs') for name in ('IO', 'System', 'Time')]
consumed += boot_interfaces + facades
provenance = {
    'repository': 'https://github.com/andreabedini/ghc-bootstrap',
    'revision': args.revision,
    'archiveURL': 'https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/' + args.revision,
    'archiveSHA256': args.archive_sha256,
    'author': 'Andrea Bedini',
    'license': 'BSD-3-Clause for original work; derived patches retain upstream licenses',
    'patchInventory': [str(p.relative_to(reference)) for p in patches],
    'patchOrder': [str(p.relative_to(reference)) for p in selected],
    'unappliedPatchReasons': {
        str(p.relative_to(reference)): superseded.get(p.name, 'Not selected by this recipe; qualification belongs to the caller.')
        for p in patches if p not in selected
    },
    'staticBootInterfaces': [str(p.relative_to(reference)) for p in boot_interfaces],
    'libraryFacades': [str(p.relative_to(reference)) for p in facades],
    'consumedFiles': {str(p.relative_to(reference)): hashlib.sha256(p.read_bytes()).hexdigest()
                      for p in consumed},
    'nixExpressionsEvaluated': [],
}
(reference / 'provenance.json').write_text(json.dumps(provenance, indent=2) + '\n')
inventory_path = root / 'source-inventory.json'
inventory = json.loads(inventory_path.read_text())
inventory['bootstrapReference'] = provenance
inventory_path.write_text(json.dumps(inventory, indent=2) + '\n')
