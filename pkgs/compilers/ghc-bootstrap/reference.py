"""Record the pinned bootstrap source inputs; never evaluate upstream Nix files."""
import argparse
import hashlib
import json
from pathlib import Path


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('root', type=Path)
parser.add_argument('--revision', required=True)
parser.add_argument('--archive-sha256', required=True)
args = parser.parse_args()
root = args.root.resolve()
reference = root / 'bootstrap-reference'
patches = sorted((reference / 'ghc622/patches').glob('*.patch'))
assert len(patches) == 19, 'unexpected pinned GHC 6.2.2 patch series'
assert 'Copyright (c) 2026, Andrea Bedini' in (reference / 'LICENSE').read_text()
consumed = patches + [reference / 'LICENSE', reference / 'README.md',
                      reference / 'ghc622/README.md']
provenance = {
    'repository': 'https://github.com/andreabedini/ghc-bootstrap',
    'revision': args.revision,
    'archiveURL': 'https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/' + args.revision,
    'archiveSHA256': args.archive_sha256,
    'author': 'Andrea Bedini',
    'license': 'BSD-3-Clause for original work; derived patches retain upstream licenses',
    'patchOrder': [str(p.relative_to(reference)) for p in patches],
    'consumedFiles': {str(p.relative_to(reference)): hashlib.sha256(p.read_bytes()).hexdigest()
                      for p in consumed},
    'nixExpressionsEvaluated': [],
}
(reference / 'provenance.json').write_text(json.dumps(provenance, indent=2) + '\n')
inventory_path = root / 'source-inventory.json'
inventory = json.loads(inventory_path.read_text())
inventory['bootstrapReference'] = provenance
inventory_path.write_text(json.dumps(inventory, indent=2) + '\n')
