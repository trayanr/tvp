"""Record immutable Andrea Bedini source inputs; never evaluate upstream Nix."""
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
assert args.patch == [patch.name for patch in patches], 'the complete ordered reference patch series is required'
assert 'Copyright (c) 2026, Andrea Bedini' in (reference / 'LICENSE').read_text()
compatibility_trees = {
    'hsboot': 'ghc622/hsboot',
    'shims': 'ghc622/shims',
    'common': 'common/shims',
    'shims-ghc': 'ghc622/shims-ghc',
    'shims-h98': 'ghc622/shims-h98',
}
compatibility = {
    str(Path(destination) / path.relative_to(reference / origin)): str(path.relative_to(reference))
    for destination, origin in compatibility_trees.items()
    for path in sorted((reference / origin).rglob('*')) if path.is_file()
}
consumed = patches + [reference / name for name in compatibility.values()]
consumed += [reference / name for name in (
    'LICENSE', 'README.md', 'ghc622/README.md', 'ghc622/nix/stage1.nix',
    'ghc622/stage1/stubs.c', 'ghc622/stage1/stubs.h',
    'ghc622/tools/convert-lexer.py',
)]
provenance = {
    'repository': 'https://github.com/andreabedini/ghc-bootstrap',
    'revision': args.revision,
    'archiveURL': 'https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/' + args.revision,
    'archiveSHA256': args.archive_sha256,
    'author': 'Andrea Bedini',
    'license': 'BSD-3-Clause for original work; derived files retain upstream licenses',
    'patchInventory': [str(p.relative_to(reference)) for p in patches],
    'patchOrder': [str(p.relative_to(reference)) for p in patches],
    'unappliedPatchReasons': {},
    'compatibilityTrees': compatibility_trees,
    'compatibilitySources': compatibility,
    'staticBootInterfaces': [name for name in compatibility.values() if name.endswith('.hs-boot')],
    'libraryFacades': [name for name in compatibility.values() if name.endswith('.hs')],
    'consumedFiles': {str(p.relative_to(reference)): hashlib.sha256(p.read_bytes()).hexdigest()
                      for p in consumed},
    'nixExpressionsEvaluated': [],
}
(reference / 'provenance.json').write_text(json.dumps(provenance, indent=2) + '\n')
inventory_path = root / 'source-inventory.json'
inventory = json.loads(inventory_path.read_text())
inventory['bootstrapReference'] = provenance
inventory_path.write_text(json.dumps(inventory, indent=2) + '\n')
