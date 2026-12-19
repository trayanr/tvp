"""Run the Happy1.19.12 gen-happy-sdist template procedure with declared cpphs.

The upstream thirteen variants must agree with the verified Hackage release.
Only blank/source-location lines are normalized for that comparison. Complete
the additional portable GLR debug suffix selected by ProduceGLRCode itself.
"""

from pathlib import Path
import hashlib
import json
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


def normalized(text):
    return '\n'.join(line for line in text.splitlines()
                     if line.strip() and not re.fullmatch(
                         r'\{-# LINE \d+ "[^"\n]*" #-\}', line))


def main(cpphs):
    root = Path.cwd()
    version = re.search(r'^version:\s*(\S+)', (root / 'happy.cabal').read_text(), re.M)
    if version is None or version[1] != '1.19.12':
        raise ValueError('unreviewed Happy template procedure')
    if len(TEMPLATES) != 14 or len({name for _, name, _ in TEMPLATES}) != 14:
        raise ValueError('invalid complete template matrix')
    (root / 'data').mkdir(exist_ok=True)
    evidence = []
    for source, name, definitions in TEMPLATES:
        target = root / 'data' / name
        # These relative source names and line pragmas follow the original
        # runCpphs source argument and hashline=False/locations=True options.
        subprocess.run([cpphs, '--linepragma', *('-D' + d + '=1' for d in definitions),
                        'templates/' + source, '-Odata/' + name], check=True, timeout=60)
        text = target.read_text()
        if not text:
            raise ValueError(('empty prepared template', name))
        reference = root / '.hackage-reference' / 'data' / name
        if name != 'GLR_Lib-debug':
            if normalized(text) != normalized(reference.read_text()):
                raise ValueError(('template differs from original release', name))
        evidence.append({'name': name, 'definitions': definitions,
                         'sha256': hashlib.sha256(target.read_bytes()).hexdigest(),
                         'originalReleaseAgreement': name != 'GLR_Lib-debug'})
    (root / 'template-agreement.json').write_text(json.dumps(evidence, indent=2) + '\n')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('usage: templates-1.19.12.py CPPHS')
    main(sys.argv[1])
