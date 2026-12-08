"""Check the complete upstream array-mhs module and release inventory."""
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
expected = {
    'Data/Array.hs',
    'Data/Array/Base.hs',
    'Data/Array/IArray.hs',
    'Data/Array/IO.hs',
    'Data/Array/IO/Safe.hs',
    'Data/Array/IO/Internals.hs',
    'Data/Array/MArray.hs',
    'Data/Array/MArray/Safe.hs',
    'Data/Array/ST.hs',
    'Data/Array/ST/Safe.hs',
    'Data/Array/Storable.hs',
    'Data/Array/Storable/Safe.hs',
    'Data/Array/Storable/Internals.hs',
    'Data/Array/Unboxed.hs',
    'Data/Array/Unsafe.hs',
    'Data/Array/IOArray.hs',
    'Data/Array/STArray.hs',
}
actual = {str(p.relative_to(root)) for p in (root / 'Data').rglob('*.hs')}
if actual != expected:
    raise ValueError('unexpected upstream module inventory')
cabal = (root / 'array-mhs.cabal').read_text()
if re.search(r'^version:\s*(\S+)', cabal, re.M).group(1) != version:
    raise ValueError('unexpected upstream source version')
(root / 'modules.list').write_text('\n'.join(sorted(actual)) + '\n')
