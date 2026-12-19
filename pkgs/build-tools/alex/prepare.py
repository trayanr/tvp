"""Inventory authored Alex2.1 sources and prepare the independent scanner stage."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys

ROOT = Path(sys.argv[1])
VERSION = sys.argv[2]
SCANNER = Path(sys.argv[3])
if VERSION != '2.1.0':
    raise ValueError('unreviewed Alex source era')
cabal = (ROOT / 'alex.cabal').read_text()
assert re.search(r'^version:\s*2\.1\.0\s*$', cabal, re.M | re.I)
expected = '''AbsSyn.hs CharSet.hs DFA.hs DFS.hs Info.hs Main.hs Map.hs NFA.hs
Output.hs ParseMonad.hs Parser.y Scan.x Set.hs Sort.hs Util.hs ghc_hooks.c'''.split()
removed = []
for name in ['Parser.hs', 'Scan.hs']:
    source = ROOT / 'src' / name
    if source.exists():
        removed.append({'path': 'src/' + name, 'sha256': hashlib.sha256(source.read_bytes()).hexdigest()})
        source.unlink()
actual = sorted(str(p.relative_to(ROOT / 'src')) for p in (ROOT / 'src').rglob('*') if p.is_file())
assert actual == sorted(expected), actual
assert hashlib.sha256(SCANNER.read_bytes()).hexdigest() == '6dc0424a780dd348166f83f67975ceb866fb8ba8a67766d4376eaf104b9a8424'
raw = ROOT / 'compiler-raw'
raw.mkdir()
for source in (ROOT / 'src').glob('*.hs'):
    shutil.copyfile(source, raw / source.name)
shutil.copyfile(SCANNER, raw / 'Scan.hs')
(raw / 'Paths_alex.hs').write_text('''module Paths_alex (version, getDataDir) where
import Data.Version (Version, makeVersion)
import System.Environment (getExecutablePath, lookupEnv)
version :: Version
version = makeVersion [2,1,0]
parentDirectory :: FilePath -> FilePath
parentDirectory path = case reverse (dropWhile (/= '/') (reverse path)) of
  [] -> "."
  "/" -> "/"
  directory -> init directory
getDataDir :: IO FilePath
getDataDir = do
  override <- lookupEnv "alex_datadir"
  case override of
    Just directory -> return directory
    Nothing -> do
      executable <- getExecutablePath
      let directory = parentDirectory (parentDirectory executable)
      return (directory ++ if directory == "/" then "share/alex-2.1.0" else "/share/alex-2.1.0")
''')
modules = sorted(p.name for p in raw.glob('*.hs')) + ['Parser.hs']
assert len(modules) == 16 and len(set(modules)) == 16
(ROOT / 'compiler-modules.json').write_text(json.dumps(sorted(modules), indent=2) + '\n')
(ROOT / 'authored-inventory.json').write_text(json.dumps({
    'version': VERSION, 'authoredSources': actual,
    'removedGeneratedInputs': removed,
    'authoredScannerSha256': hashlib.sha256(SCANNER.read_bytes()).hexdigest(),
    'freshParserInput': 'src/Parser.y', 'freshScannerInput': 'src/Scan.x',
    'modules': sorted(modules),
}, indent=2) + '\n')
