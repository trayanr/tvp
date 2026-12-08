"""Prepare the complete authored hsc2hs0.65 sources from the verified GHC bundle."""
import json
from pathlib import Path
import shutil
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
cc = sys.argv[3]
include = sys.argv[4]
assert version == '0.65'
source = root / 'ghc/utils/hsc2hs'
actual = sorted(p.name for p in source.iterdir() if p.is_file())
assert actual == ['Main.hs', 'Makefile', 'hsc2hs.sh', 'template-hsc.h'], actual
assert 'version = "hsc2hs version 0.65\\n"' in (source / 'Main.hs').read_text()
raw = root / 'compiler-raw'
raw.mkdir()
shutil.copyfile(source / 'Main.hs', raw / 'Main.hs')
(raw / 'Config.hs').write_text('''module Config where
cDEFAULT_TMPDIR :: String
cDEFAULT_TMPDIR = "/tmp"
cGCC :: String
cGCC = ''' + json.dumps(cc) + '''
cMhsInclude :: String
cMhsInclude = ''' + json.dumps(include) + '''
progNameSuffix :: String
progNameSuffix = ""
pathSep :: Char
pathSep = '/'
''')
(root / 'source-inventory.json').write_text(json.dumps({
    'toolVersion': version, 'sourceBundle': 'ghc-6.2.2',
    'authoredSourceFiles': actual,
    'compilerModules': ['Main.hs', 'Config.hs'],
    'generatedMetadata': {'compiler': cc, 'ffiInclude': include, 'executableSuffix': '', 'pathSeparator': '/'},
}, indent=2) + '\n')
