"""Regenerate three authored GHC7.8 lexers and compare all non-location text."""
from pathlib import Path
import difflib
import re
import subprocess
import sys
import tarfile

archive, alex = sys.argv[1:]
products = ['compiler/cmm/CmmLex', 'compiler/parser/Lexer', 'utils/genprimopcode/Lexer']
skip = re.compile(r'^\s*$|^\{-# LINE \d+ "[^"]*" #-\}$|^#\s+\d+ "[^"]*"(?:\s+\d+)*$')


def normalized(text):
    return [line for line in text.splitlines() if not skip.match(line)]


with tarfile.open(archive, 'r:*') as source:
    for product in products:
        grammar = Path(product + '.x')
        grammar.parent.mkdir(parents=True, exist_ok=True)
        authored = source.extractfile('ghc-7.8.4/' + product + '.x.source')
        shipped = source.extractfile('ghc-7.8.4/' + product + '.hs')
        assert authored is not None and shipped is not None, product
        grammar.write_bytes(authored.read())
        expected = normalized(shipped.read().decode())
        generated = Path(product + '.hs')
        # GHC7.8's mk/config.mk.in sets SRC_ALEX_OPTS=-g and, for Alex3,
        # compiler_ALEX_OPTS=--latin1: the compiler handles Unicode itself.
        # genprimopcode is outside that compiler-specific encoding choice.
        options = ['-g'] + (['--latin1'] if product.startswith('compiler/') else [])
        subprocess.run([alex, *options, '-o', str(generated), str(grammar)], check=True, timeout=120)
        actual = normalized(generated.read_text())
        if expected != actual:
            sys.stderr.writelines(line + '\n' for line in difflib.unified_diff(
                expected, actual, fromfile=product + ':official', tofile=product + ':fresh'))
            raise SystemExit('Exact Alex3.1.3 GHC lexer comparison failed: ' + product)
        print('Alex3.1.3 exact regenerated lexer matches: ' + product, file=sys.stderr)
print('alex-ghc784-lexers-ok')
