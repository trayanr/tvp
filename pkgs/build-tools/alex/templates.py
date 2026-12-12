"""Perform Setup.lhs's complete eight-way template procedure without GHC/Cabal."""
from pathlib import Path
import re
import subprocess
import sys

cc = sys.argv[1]
output = Path('templates-prepared')
output.mkdir()
entries = [
    ('GenericTemplate.hs', 'AlexTemplate', []),
    ('GenericTemplate.hs', 'AlexTemplate-ghc', ['ALEX_GHC']),
    ('GenericTemplate.hs', 'AlexTemplate-debug', ['ALEX_DEBUG']),
    ('GenericTemplate.hs', 'AlexTemplate-ghc-debug', ['ALEX_GHC', 'ALEX_DEBUG']),
    ('wrappers.hs', 'AlexWrapper-basic', ['ALEX_BASIC']),
    ('wrappers.hs', 'AlexWrapper-posn', ['ALEX_POSN']),
    ('wrappers.hs', 'AlexWrapper-monad', ['ALEX_MONAD']),
    ('wrappers.hs', 'AlexWrapper-gscan', ['ALEX_GSCAN']),
]
for source, name, macros in entries:
    result = subprocess.run([cc, '-E', '-undef', '-traditional', '-x', 'c',
                             *['-D' + m for m in macros], 'templates/' + source],
                            check=True, text=True, capture_output=True)
    text = re.sub(r'^#\s+(\d+)\s+("[^"]*")(?:\s+\d+)*[^\n]*',
                  r'{-# LINE \1 \2 #-}', result.stdout, flags=re.M)
    text = re.sub(r'\$(Id:.*?)\$', r'\1', text)
    assert text.strip(), name
    (output / name).write_text(text)
