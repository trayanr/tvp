"""Compare complete portable/packed DFA data in Alex3.2.5's multiline format."""

from pathlib import Path
import re
import struct
import sys

plain, packed = [Path(name).read_text() for name in sys.argv[1:]]
for name in ['base', 'table', 'check', 'deflt']:
    lhs = re.findall(r'^alex_' + name + r' = listArray \(0 :: Int,\s*(\d+)\)\s*\[([^]]*)\]',
                     plain, re.M)
    rhs = re.findall(r'^alex_' + name + r' = AlexA#\s*\n\s*"((?:\\x[0-9a-f]{2})*)"#$',
                     packed, re.M)
    assert len(lhs) == len(rhs) == 1, name
    upper, values = lhs[0]
    values = [int(value.strip()) for value in values.split(',')]
    assert len(values) == int(upper) + 1, name
    encoded = bytes(int(value, 16) for value in re.findall(r'\\x([0-9a-f]{2})', rhs[0]))
    width = 4 if name == 'base' else 2
    assert len(encoded) == width * len(values), name
    actual = list(struct.unpack('<' + ('i' if width == 4 else 'h') * len(values), encoded))
    assert actual == values, name


def accept(text):
    # Preserve the entire acceptance array, including nested predicates. The
    # following action array is a separate definition in this output era.
    matches = re.findall(r'^alex_accept = (.*?)(?=^alex_actions(?: ::| =))', text, re.M | re.S)
    assert len(matches) == 1
    return matches[0]


assert accept(plain) == accept(packed)
print('alex: fresh portable/GHC DFA tables and acceptance actions agree', file=sys.stderr)
