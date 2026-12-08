"""Preprocess an exact authored/freshly regenerated Alex compiler stage."""
import json
from pathlib import Path
import subprocess
import sys

stage = Path(sys.argv[1])
cpphs = sys.argv[2]
modules = json.loads(Path('compiler-modules.json').read_text())
raw = Path('compiler-raw')
assert sorted(p.name for p in raw.glob('*.hs')) == modules
stage.mkdir()
for name in modules:
    assert Path(name).name == name and name.endswith('.hs')
    subprocess.run([cpphs, '--noline', '-D__MHS__=1', str(raw / name), '-O' + str(stage / name)], check=True)
(stage / 'processed-modules.json').write_text(json.dumps(modules, indent=2) + '\n')
