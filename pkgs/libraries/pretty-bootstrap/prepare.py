"""Verify the complete reviewed pretty source-module inventory."""
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
if version != '1.1.3.6':
    raise ValueError('unreviewed pretty source era')
cabal = (root / 'pretty.cabal').read_text()
if re.search(r'^version:\s*(\S+)', cabal, re.M | re.I).group(1) != version:
    raise ValueError('unexpected upstream source version')
public = [
    'Text.PrettyPrint',
    'Text.PrettyPrint.HughesPJ',
    'Text.PrettyPrint.HughesPJClass',
    'Text.PrettyPrint.Annotated',
    'Text.PrettyPrint.Annotated.HughesPJ',
    'Text.PrettyPrint.Annotated.HughesPJClass',
]
actual_public = re.findall(r'^\s+(Text\.[\w.]+)\s*$',
                           cabal.split('exposed-modules:')[1].split('build-depends:')[0], re.M)
actual_files = sorted(str(p.relative_to(root / 'src')) for p in (root / 'src').rglob('*.hs'))
expected_files = sorted(name.replace('.', '/') + '.hs' for name in public)
if actual_public != public or actual_files != expected_files:
    raise ValueError('unexpected complete module/API inventory')
(root / 'modules.list').write_text(''.join('src/' + name + '\n' for name in actual_files))
