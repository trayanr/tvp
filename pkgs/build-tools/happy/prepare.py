"""Prepare reviewed authored Happy sources without a generated parser seed.

Usage: prepare.py ROOT VERSION

Run once after source patches, before per-stage CPP. The helper creates
compiler-raw/ (plain .hs modules), fixed initial/full module lists, exact fresh
grammar mappings and an inventory.
Grammar .ly inputs and original templates remain at their upstream paths.
Generated parser modules must subsequently be produced by the declared tool.
"""

import json
from pathlib import Path
import re
import shutil
import sys


SOURCE_FILES = {
    '1.19.5': '''
        ARRAY-NOTES AbsSyn.lhs AttrGrammar.lhs AttrGrammarParser.ly First.lhs
        GenUtils.lhs Grammar.lhs Info.lhs LALR.lhs Lexer.lhs Main.lhs NameSet.hs
        ParamRules.hs ParseMonad.hs Parser.ly ProduceCode.lhs ProduceGLRCode.lhs
        Target.lhs
    '''.split(),
    '1.21.0': '''
        ARRAY-NOTES AbsSyn.lhs AttrGrammar.lhs AttrGrammarParser.ly First.lhs
        GenUtils.lhs Grammar.lhs Info.lhs LALR.lhs Lexer.lhs Main.lhs NameSet.hs
        ParamRules.hs ParseMonad.hs ParseMonad/Bootstrapped.hs
        ParseMonad/Class.hs ParseMonad/Oracle.hs Parser.hs Parser/Bootstrapped.ly
        Parser/Oracle.hs PrettyGrammar.hs ProduceCode.lhs ProduceGLRCode.lhs
        Tabular.lhs Target.lhs
    '''.split(),
}
GENERATED_MODULES = {
    '1.19.5': ['Parser.hs', 'AttrGrammarParser.hs'],
    '1.21.0': ['Parser/Bootstrapped.hs', 'AttrGrammarParser.hs'],
}
GRAMMAR_INPUTS = {
    '1.19.5': ['src/Parser.ly', 'src/AttrGrammarParser.ly'],
    '1.21.0': ['src/Parser/Bootstrapped.ly', 'src/AttrGrammarParser.ly'],
}
CPP = re.compile(r'^\s*#\s*(if|ifdef|ifndef|elif|else|endif|define|undef|include|line|pragma|error|warning)\b')


def unlit(path):
    text = path.read_text()
    if r'\begin{code}' in text or r'\end{code}' in text:
        raise ValueError(('unreviewed literate format', str(path)))
    if not any(line.startswith('>') for line in text.splitlines()):
        raise ValueError(('missing bird-style source', str(path)))
    # Keep line numbers and outer CPP selections; prose never becomes code.
    return ''.join(line[1:] if line.startswith('>') else line if CPP.match(line)
                   else '\n' for line in text.splitlines(keepends=True))


def prepare(root, version):
    if version not in SOURCE_FILES:
        raise ValueError(('unreviewed Happy source era', version))
    cabal = (root / 'happy.cabal').read_text()
    match = re.search(r'^version:\s*(\S+)', cabal, re.M | re.I)
    if match is None or match.group(1) != version:
        raise ValueError('unexpected Happy source version')

    removed = []
    # The 1.19.5 archive includes parser outputs under dist. They are never
    # copied into compiler-raw, even for the historical compiler bridge.
    dist = root / 'dist'
    if dist.exists():
        removed.extend(str(path.relative_to(root)) for path in dist.rglob('*')
                       if path.is_file())
        shutil.rmtree(dist)
    for name in GENERATED_MODULES[version]:
        path = root / 'src' / name
        if path.exists():
            removed.append(str(path.relative_to(root)))
            path.unlink()

    actual = sorted(str(path.relative_to(root / 'src'))
                    for path in (root / 'src').rglob('*') if path.is_file())
    if actual != sorted(SOURCE_FILES[version]):
        raise ValueError(('unexpected complete Happy source inventory', actual))
    output = root / 'compiler-raw'
    output.mkdir()
    modules = []
    for name in actual:
        source = root / 'src' / name
        if source.suffix not in ('.hs', '.lhs'):
            continue
        target = output / Path(name).with_suffix('.hs')
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(unlit(source) if source.suffix == '.lhs' else source.read_text())
        modules.append(str(target.relative_to(root)))

    numbers = ','.join(version.split('.'))
    (output / 'Paths_happy.hs').write_text('''\
module Paths_happy (version, getDataDir) where

import Data.Version (Version, makeVersion)
import System.Environment (getExecutablePath, lookupEnv)

version :: Version
version = makeVersion [''' + numbers + ''']

-- getExecutablePath returns a canonical absolute path on this POSIX profile.
-- Keep this generated metadata base-only instead of borrowing the compiler's
-- private, partial System.FilePath implementation.
parentDirectory :: FilePath -> FilePath
parentDirectory path =
  case reverse (dropWhile (/= '/') (reverse path)) of
    [] -> "."
    "/" -> "/"
    directory -> init directory

-- Preserve Cabal's explicit data-directory override. The installed default
-- follows the native executable across the artifact/finalization boundary.
getDataDir :: IO FilePath
getDataDir = do
  override <- lookupEnv "happy_datadir"
  case override of
    Just directory -> return directory
    Nothing -> do
      executable <- getExecutablePath
      let directory = parentDirectory (parentDirectory executable)
      return (directory ++ if directory == "/" then "share/happy" else "/share/happy")
''')
    modules.append('compiler-raw/Paths_happy.hs')
    (root / 'compiler-modules.list').write_text(''.join(name + '\n' for name in sorted(modules)))
    fresh_modules = ['compiler-raw/' + name for name in GENERATED_MODULES[version]]
    full_modules = sorted(modules + fresh_modules)
    (root / 'compiler-full-modules.list').write_text(''.join(name + '\n' for name in full_modules))
    grammars = [
        {'input': source, 'output': output}
        for source, output in zip(GRAMMAR_INPUTS[version], fresh_modules)
    ]
    (root / 'compiler-grammars.json').write_text(json.dumps(grammars, indent=2) + '\n')
    (root / 'generated-inputs-removed.json').write_text(json.dumps(sorted(removed), indent=2) + '\n')
    inventory = {
        'version': version,
        'authoredSourceFiles': actual,
        'compilerModules': sorted(modules),
        'fullCompilerModules': full_modules,
        'freshGeneratedGrammars': grammars,
        'requiredFreshGeneratedModules': GENERATED_MODULES[version],
        'bootstrapParser': 'authored-oracle' if version == '1.21.0' else 'declared-source-built-happy',
    }
    (root / 'compiler-inventory.json').write_text(json.dumps(inventory, indent=2) + '\n')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        raise SystemExit('usage: prepare.py ROOT VERSION')
    prepare(Path(sys.argv[1]), sys.argv[2])
