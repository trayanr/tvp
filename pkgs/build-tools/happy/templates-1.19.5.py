"""Produce every reviewed Happy 1.19.5 template with the declared cpphs.

Usage: templates-1.19.5.py ROOT OUTPUT CPPHS

The first thirteen records are Setup.lhs's complete installation matrix. The
fourteenth repairs its missing portable GLR debug template, already selected by
the upstream generator's supported -ald mode.
"""

from pathlib import Path
import re
import subprocess
import sys


TEMPLATES = [
    ('GenericTemplate.hs', 'HappyTemplate', []),
    ('GenericTemplate.hs', 'HappyTemplate-ghc', ['HAPPY_GHC']),
    ('GenericTemplate.hs', 'HappyTemplate-coerce', ['HAPPY_GHC', 'HAPPY_COERCE']),
    ('GenericTemplate.hs', 'HappyTemplate-arrays', ['HAPPY_ARRAY']),
    ('GenericTemplate.hs', 'HappyTemplate-arrays-ghc', ['HAPPY_ARRAY', 'HAPPY_GHC']),
    ('GenericTemplate.hs', 'HappyTemplate-arrays-coerce', ['HAPPY_ARRAY', 'HAPPY_GHC', 'HAPPY_COERCE']),
    ('GenericTemplate.hs', 'HappyTemplate-arrays-debug', ['HAPPY_ARRAY', 'HAPPY_DEBUG']),
    ('GenericTemplate.hs', 'HappyTemplate-arrays-ghc-debug', ['HAPPY_ARRAY', 'HAPPY_GHC', 'HAPPY_DEBUG']),
    ('GenericTemplate.hs', 'HappyTemplate-arrays-coerce-debug', ['HAPPY_ARRAY', 'HAPPY_GHC', 'HAPPY_COERCE', 'HAPPY_DEBUG']),
    ('GLR_Base.hs', 'GLR_Base', []),
    ('GLR_Lib.hs', 'GLR_Lib', []),
    ('GLR_Lib.hs', 'GLR_Lib-ghc', ['HAPPY_GHC']),
    ('GLR_Lib.hs', 'GLR_Lib-ghc-debug', ['HAPPY_GHC', 'HAPPY_DEBUG']),
    ('GLR_Lib.hs', 'GLR_Lib-debug', ['HAPPY_DEBUG']),
]


def munge_line(line):
    # Match Setup's source-line normalization. --noline normally makes the
    # first case unnecessary, but preserve it for explicit source directives.
    match = re.fullmatch(r'\s*#\s*(\d+)\s+("[^"\n]*")(?:\s+\S+)?\s*', line)
    if match:
        return '{-# LINE ' + match[1] + ' ' + match[2] + ' #-}'
    if re.match(r'^\s*(?:--\s*)?\$\s*Id\s*:', line):
        return line.replace('$', '')
    return line


def main(root, output, cpphs):
    cabal = (root / 'happy.cabal').read_text()
    version = re.search(r'^version:\s*(\S+)', cabal, re.M | re.I)
    if version is None or version[1] != '1.19.5':
        raise ValueError('unreviewed Happy template era')
    if len(TEMPLATES) != 14 or len({name for _, name, _ in TEMPLATES}) != 14:
        raise ValueError('invalid complete template matrix')
    output.mkdir()
    for source, name, definitions in TEMPLATES:
        target = output / name
        subprocess.run([cpphs, '--noline', *('-D' + name for name in definitions),
                        str(root / 'templates' / source), '-O' + str(target)], check=True)
        text = target.read_text()
        if not text:
            raise ValueError(('empty prepared template', name))
        target.write_text(''.join(munge_line(line) + '\n' for line in text.splitlines()))


if __name__ == '__main__':
    if len(sys.argv) != 4:
        raise SystemExit('usage: templates-1.19.5.py ROOT OUTPUT CPPHS')
    main(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3])
