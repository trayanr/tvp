"""Regenerate and preprocess the selected GHC compiler in ordinary Buildbot CI."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('root', type=Path)
for name in ('cpphs', 'cpp', 'happy', 'alex', 'genprimopcode'):
    parser.add_argument('--' + name, required=True)
args = parser.parse_args()
root = args.root.resolve()
manifest = json.loads((root / 'compiler-source-manifest.json').read_text())
configuration = json.loads((root / 'source-inventory.json').read_text())['configuration']
assert configuration['registerProfile'] == 'unregistered'
target_definitions = ['-DNO_REGS=1', '-DUSE_MINIINTERPRETER=1']

def execute(command, *, output=None, source=None):
    with (output.open('wb') if output else open('/dev/null', 'wb')) as target:
        if source:
            with source.open('rb') as stream:
                subprocess.run(command, cwd=root, stdin=stream, stdout=target, check=True)
        else:
            subprocess.run(command, cwd=root, stdout=target, check=True)

for grammar, generator in manifest['grammarGenerators'].items():
    output = root / generator['output']
    assert not output.exists(), 'shipped generated parser reached build'
    tool = args.alex if generator['tool'] == 'alex' else args.happy
    # Portable tables use the declared array SDK, not GHC's private primitives.
    execute([tool, '-o' + str(output), str(root / grammar)])
    assert output.stat().st_size > 0
primops = root / 'ghc/compiler/prelude/primops.txt'
execute([args.cpp, '-traditional-cpp', '-P', '-x', 'c', '-I' + str(root / 'ghc/includes'), *target_definitions,
         str(root / 'ghc/compiler/prelude/primops.txt.pp')], output=primops)
for filename, mode in manifest['primopGenerators'].items():
    execute([args.genprimopcode, mode], source=primops, output=root / 'ghc/compiler' / filename)
prepared = root / 'compiler-prepared'
prepared.mkdir()
includes = ['-I' + str(root / name) for name in manifest['cppIncludeDirectories']]
for filename in manifest['moduleSources']:
    source = root / filename
    assert source.is_file(), filename
    # Preserve authored LaTeX/bird code blocks, then use declared cpphs.
    try:
        text = source.read_text(encoding='utf8')
    except UnicodeDecodeError:
        assert filename == 'ghc/compiler/parser/Ctype.lhs', filename
        text = source.read_bytes().decode('latin1')
    if source.suffix == '.lhs':
        if '\\begin{code}' in text:
            parts = []
            inside = False
            for line in text.splitlines(True):
                if line.strip() == '\\begin{code}': inside = True
                elif line.strip() == '\\end{code}': inside = False
                else: parts.append(line if inside or line.startswith('#') else '\n')
            assert not inside
            text = ''.join(parts)
        else:
            text = ''.join(line[1:] if line.startswith('>') else '\n'
                           for line in text.splitlines(True))
    raw = prepared / (source.stem + '.input')
    raw.write_text(text)
    target = prepared / (source.stem + '.hs')
    # Included C headers contain C89 comments, not Haskell declarations.
    execute([args.cpphs, '--noline', '--strip', *['-D' + d for d in manifest['cppDefinitions']],
             *target_definitions, *includes, str(raw), '-O' + str(target)])
    assert target.is_file() and target.stat().st_size > 0, target
    raw.unlink()
receipt = json.loads((root / 'source-inventory.json').read_text())
receipt['generatedCompilerModules'] = {
    path.name: hashlib.sha256(path.read_bytes()).hexdigest()
    for path in sorted(prepared.glob('*.hs'))
}
receipt['targetCppDefinitions'] = target_definitions
receipt['generationTools'] = {name: getattr(args, name) for name in
                             ('cpphs', 'cpp', 'happy', 'alex', 'genprimopcode')}
(root / 'source-inventory.json').write_text(json.dumps(receipt, indent=2) + '\n')
