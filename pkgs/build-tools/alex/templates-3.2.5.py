"""Reconstruct Alex3.2.5's complete gen-alex-sdist template matrix."""

from pathlib import Path
import hashlib
import json
import re
import subprocess
import sys


TEMPLATES = [
    ('GenericTemplate.hs', 'AlexTemplate', []),
    ('GenericTemplate.hs', 'AlexTemplate-ghc', ['ALEX_GHC']),
    ('GenericTemplate.hs', 'AlexTemplate-ghc-nopred', ['ALEX_GHC', 'ALEX_NOPRED']),
    ('GenericTemplate.hs', 'AlexTemplate-ghc-debug', ['ALEX_GHC', 'ALEX_DEBUG']),
    ('GenericTemplate.hs', 'AlexTemplate-debug', ['ALEX_DEBUG']),
    ('wrappers.hs', 'AlexWrapper-basic', ['ALEX_BASIC']),
    ('wrappers.hs', 'AlexWrapper-basic-bytestring', ['ALEX_BASIC_BYTESTRING']),
    ('wrappers.hs', 'AlexWrapper-strict-bytestring', ['ALEX_STRICT_BYTESTRING']),
    ('wrappers.hs', 'AlexWrapper-posn', ['ALEX_POSN']),
    ('wrappers.hs', 'AlexWrapper-posn-bytestring', ['ALEX_POSN_BYTESTRING']),
    ('wrappers.hs', 'AlexWrapper-monad', ['ALEX_MONAD']),
    ('wrappers.hs', 'AlexWrapper-monad-bytestring', ['ALEX_MONAD_BYTESTRING']),
    ('wrappers.hs', 'AlexWrapper-monadUserState', ['ALEX_MONAD', 'ALEX_MONAD_USER_STATE']),
    ('wrappers.hs', 'AlexWrapper-monadUserState-bytestring', ['ALEX_MONAD_BYTESTRING', 'ALEX_MONAD_USER_STATE']),
    ('wrappers.hs', 'AlexWrapper-gscan', ['ALEX_GSCAN']),
]


def normalized(text):
    return '\n'.join(line for line in text.splitlines()
                     if line.strip() and not re.fullmatch(
                         r'\{-# LINE \d+ "[^"\n]*" #-\}', line))


def main(cpphs):
    version = re.search(r'^version:\s*(\S+)', Path('alex.cabal').read_text(), re.M)
    assert version and version[1] == '3.2.5'
    assert len(TEMPLATES) == len({name for _, name, _ in TEMPLATES}) == 15
    output = Path('data')
    output.mkdir()
    evidence = []
    for source, name, definitions in TEMPLATES:
        subprocess.run([cpphs, '--linepragma', *('-D' + d + '=1' for d in definitions),
                        'templates/' + source, '-Odata/' + name], check=True, timeout=60)
        target = output / name
        reference = Path('shipped/templates') / name
        assert target.stat().st_size
        assert normalized(target.read_text()) == normalized(reference.read_text()), name
        evidence.append({'name': name, 'definitions': definitions,
                         'sha256': hashlib.sha256(target.read_bytes()).hexdigest(),
                         'originalReleaseAgreement': True})
    Path('template-agreement.json').write_text(json.dumps(evidence, indent=2) + '\n')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('usage: templates-3.2.5.py CPPHS')
    main(sys.argv[1])
