"""Inventory complete authored genprimopcode from the verified GHC6.2.2 bundle."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
assert version == '6.2.2'
assert (root / 'ghc/VERSION').read_text().strip() == (
    'The Glasgow Haskell Compiler, version ' + version
)
source = root / 'ghc/utils/genprimopcode'
actual = sorted(p.name for p in source.iterdir() if p.is_file())
assert actual == ['Main.hs', 'Makefile'], actual
text = (source / 'Main.hs').read_text()
known_args = re.search(r'known_args\s*\n\s*=\s*\[(.*?)\n\s*\]', text, re.S)
assert known_args is not None
commands = re.findall(r'"(--[a-z-]+)"', known_args.group(1))
expected = [
    '--data-decl', '--has-side-effects', '--out-of-line', '--commutable',
    '--needs-wrapper', '--can-fail', '--strictness', '--usage',
    '--primop-primop-info', '--primop-tag', '--primop-list',
    '--make-haskell-wrappers', '--make-latex-doc',
]
assert commands == expected, commands
assert '__GLASGOW_HASKELL__' not in text
assert 'import Text.ParserCombinators.Parsec' in text
assert 'else pzero' in text
raw = root / 'compiler-raw'
raw.mkdir()
shutil.copyfile(source / 'Main.hs', raw / 'Main.hs')
(root / 'source-inventory.json').write_text(json.dumps({
    'catalogueVersion': version,
    'versionIdentity': 'ghc-source-bundle',
    'sourceBundle': 'ghc-' + version,
    'authoredSourceFiles': actual,
    'authoredSourceSha256': {
        name: hashlib.sha256((source / name).read_bytes()).hexdigest()
        for name in actual
    },
    'compilerModules': ['Main.hs'],
    'commands': commands,
    'parsecInterface': 'Text.ParserCombinators.Parsec with legacy pzero',
    'standaloneVersionCommand': False,
}, indent=2) + '\n')
