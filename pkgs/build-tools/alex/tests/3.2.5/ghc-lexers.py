"""Regenerate all four shipped GHC8.8.4/Cabal scanners without text waivers."""

from pathlib import Path
import difflib
import re
import subprocess
import sys
import tarfile

archive, alex = sys.argv[1:]
skip = re.compile(r'^\s*$|^\{-# LINE \d+ "[^"]*" #-\}$|^#\s+\d+ "[^"]*"(?:\s+\d+)*$')


def normalized(text):
    return [line for line in text.splitlines() if not skip.match(line)]


# The first three use mk/config.mk.in: SRC_ALEX_OPTS=-g, with --latin1
# only for compiler sources. Cabal's own Makefile regenerates its fourth
# product from boot/Lexer.x with --latin1 --ghc.
products = [
    ('compiler/cmm/CmmLex.x.source', 'compiler/cmm/CmmLex.hs',
     'compiler/cmm/CmmLex.x', ['-g', '--latin1']),
    ('compiler/parser/Lexer.x.source', 'compiler/parser/Lexer.hs',
     'compiler/parser/Lexer.x', ['-g', '--latin1']),
    ('utils/genprimopcode/Lexer.x.source', 'utils/genprimopcode/Lexer.hs',
     'utils/genprimopcode/Lexer.x', ['-g']),
    ('libraries/Cabal/boot/Lexer.x', 'libraries/Cabal/Cabal/Distribution/Fields/Lexer.hs',
     'boot/Lexer.x', ['--latin1', '--ghc']),
]

with tarfile.open(archive, 'r:*') as source:
    for number, (authored_name, product, input_name, options) in enumerate(products):
        authored = source.extractfile('ghc-8.8.4/' + authored_name)
        shipped = source.extractfile('ghc-8.8.4/' + product)
        assert authored is not None and shipped is not None, product
        directory = Path('official-lexer-' + str(number))
        directory.mkdir()
        grammar = directory / input_name
        grammar.parent.mkdir(parents=True, exist_ok=True)
        grammar.write_bytes(authored.read())
        # Preserve the original Cabal-relative input path while using a stable
        # separate output name. Source-location lines are normalized below.
        generated = directory / 'Fresh.hs'
        subprocess.run([alex, *options, '-o', 'Fresh.hs', input_name], cwd=directory,
                       check=True, timeout=120)
        expected = normalized(shipped.read().decode())
        actual = normalized(generated.read_text())
        if expected != actual:
            sys.stderr.writelines(line + '\n' for line in difflib.unified_diff(
                expected, actual, fromfile=product + ':official', tofile=product + ':fresh'))
            raise SystemExit('Exact Alex3.2.5 GHC8.8.4 source comparison failed: ' + product)
        print('Alex3.2.5 exact regenerated lexer matches: ' + product, file=sys.stderr)
print('alex-ghc884-lexers-ok')
