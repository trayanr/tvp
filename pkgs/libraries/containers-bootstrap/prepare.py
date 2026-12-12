"""Verify the complete containers source/API era against its reviewed inventory."""
import json
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
manifest = json.loads(Path(sys.argv[3]).read_text())
cabal = (root / 'containers.cabal').read_text()
if re.search(r'^version:\s*(\S+)', cabal, re.M | re.I).group(1) != version:
    raise ValueError('unexpected upstream source version')
if manifest['version'] != version:
    raise ValueError('unreviewed source era')
public = re.findall(r'^\s+(Data\.[\w.]+)\s*$',
                    cabal.split('exposed-modules:')[1].split('other-modules:')[0], re.M)
internal = re.findall(r'^\s+((?:Data|Utils)\.[\w.]+)\s*$',
                      cabal.split('other-modules:')[1].split('include-dirs:')[0], re.M)
actual = sorted(str(p.relative_to(root / 'src')) for p in (root / 'src').rglob('*.hs'))
if (public, internal, actual) != (manifest['public'], manifest['internal'], manifest['files']):
    raise ValueError('unexpected complete module/API inventory')
(root / 'modules.list').write_text(''.join('src/' + name + '\n' for name in actual))
