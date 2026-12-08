"""Bind the shipped manual template to the final, rather than artifact, output."""
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
source = root / 'share/doc/happy/source/doc/happy.1.in'
text = source.read_text()
for name, value in {
    'LIBDIR': str(root / 'share/happy'),
    'DOCDIR': str(root / 'share/doc/happy/source/doc'),
    'VERSION': version,
}.items():
    if '@' + name + '@' not in text:
        raise ValueError(('unexpected manual interface', name))
    text = text.replace('@' + name + '@', value)
if re.search(r'@\w+@', text):
    raise ValueError('unresolved manual variable')
target = root / 'share/man/man1/happy.1'
target.parent.mkdir(parents=True, exist_ok=True)
target.write_text(text)
