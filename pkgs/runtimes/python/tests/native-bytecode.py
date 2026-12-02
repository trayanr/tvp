"""Check finalized bytecode is independent of filesystem insertion order."""
from pathlib import Path
import os
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

package, finalizer, shell = sys.argv[1:]
python = str(Path(package) / 'bin/python3')
tag = subprocess.check_output([
    python, '-I', '-B', '-c', 'import sys; print(sys.implementation.cache_tag)',
], text=True).strip()
sources = {'a_entity.py': "value = '\u00e4'\n", 'z_identifier.py': '\u00e4 = 1\n'}
runner = '''
from pathlib import Path
import runpy, sys

finalizer, root, shell, reverse = sys.argv[1:]
rglob, glob = Path.rglob, Path.glob

def source_paths(self, pattern):
    paths = list(rglob(self, pattern))
    return iter(sorted(paths, reverse=reverse == 'yes') if pattern == '*.py' else paths)

def cache_paths(self, pattern):
    return iter(sorted(glob(self, pattern), reverse=reverse == 'yes'))

# Exercise both filesystem enumeration orders, regardless of the host filesystem.
Path.rglob, Path.glob = source_paths, cache_paths
sys.argv = [finalizer, root, shell, '']
runpy.run_path(finalizer, run_name='__main__')
'''

with TemporaryDirectory() as temporary:
    root = Path(temporary) / 'output'

    def finalize(order, reverse):
        root.mkdir()
        (root / 'bin').mkdir()
        (root / 'bin/python3').symlink_to(python)
        library = root / 'lib/fixture'
        library.mkdir(parents=True)
        caches = library / '__pycache__'
        caches.mkdir()
        for name in order:
            source = library / name
            source.write_text(sources[name], encoding='utf-8')
            # Historical Python uses timestamp invalidation rather than hashes.
            os.utime(source, (1, 1))
            for suffix in ('', '.opt-1', '.opt-2'):
                (caches / (source.stem + '.' + tag + suffix + '.pyc')).write_bytes(b'')
        subprocess.run([
            sys.executable, '-B', '-c', runner, finalizer, str(root), shell, reverse,
        ], check=True)
        result = {p.name: p.read_bytes() for p in caches.iterdir()}
        shutil.rmtree(root)
        return result

    forward = finalize(list(sources), 'no')
    reverse = finalize(list(reversed(sources)), 'yes')
    different = [name for name in forward if forward[name] != reverse[name]]
    assert not different, different
    assert len(forward) == 6 and forward.keys() == reverse.keys()

print('reproducible')
