"""Extract GHC7.4.2 authored parser inputs and pristine comparison outputs."""
from pathlib import Path
import sys
import tarfile

parsers = [
    ('compiler/parser/Parser.y.pp', 'compiler/parser/Parser.hs'),
    ('compiler/parser/ParserCore.y', 'compiler/parser/ParserCore.hs'),
    ('compiler/cmm/CmmParse.y', 'compiler/cmm/CmmParse.hs'),
    ('utils/hpc/HpcParser.y', 'utils/hpc/HpcParser.hs'),
    ('utils/haddock/src/Haddock/Parse.y', 'utils/haddock/src/Haddock/Parse.hs'),
    ('utils/genprimopcode/Parser.y', 'utils/genprimopcode/Parser.hs'),
]
with tarfile.open(sys.argv[1], 'r:bz2') as archive:
    for grammar, generated in parsers:
        for source, target in [(grammar + '.source', Path('authored') / grammar),
                               (generated, Path('expected') / generated)]:
            member = archive.getmember('ghc-7.4.2/' + source)
            if not member.isfile():
                raise ValueError('Expected regular source member: ' + source)
            data = archive.extractfile(member).read()
            if source == generated and b'-- parser produced by Happy Version 1.18.6' not in data:
                raise ValueError('Wrong shipped parser identity: ' + generated)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
Path('parsers.tsv').write_text(''.join(f'{grammar}\t{generated}\n' for grammar, generated in parsers))
