"""Preprocess a complete, fixed authored/freshly-generated Happy stage."""
import json
from pathlib import Path
import subprocess
import sys

stage = Path(sys.argv[1])
manifest = Path(sys.argv[2])
cpphs = sys.argv[3]
flags = sys.argv[4:]
names = manifest.read_text().splitlines()
if not names or len(names) != len(set(names)):
    raise ValueError('empty or duplicate compiler module manifest')
sources = [Path(name) for name in names]
if any(path.parts[0] != 'compiler-raw' or '..' in path.parts
       or path.suffix != '.hs' for path in sources):
    raise ValueError('unexpected compiler module path')
actual = sorted(str(path) for path in Path('compiler-raw').rglob('*.hs'))
if actual != sorted(names):
    raise ValueError(('incomplete Happy compiler stage', actual, names))
stage.mkdir()
for source in sources:
    target = stage / source.relative_to('compiler-raw')
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([cpphs, '--noline', *flags, str(source), '-O' + str(target)], check=True)
(stage / 'processed-modules.json').write_text(json.dumps({
    'modules': names, 'flags': flags,
}, indent=2) + '\n')
