"""Compare newly generated portable and GHC packed output; never a seed input."""
import pathlib
import re
import struct
import sys

plain = pathlib.Path(sys.argv[1]).read_text()
packed = pathlib.Path(sys.argv[2]).read_text()
for name in ("base", "table", "check", "deflt"):
    lhs = re.findall(r"^alex_" + name + r" = listArray \(0,([0-9]+)\) \[([^\n]*)\]$", plain, re.M)
    rhs = re.findall(r'^alex_' + name + r' = AlexA# "((?:\\x[0-9a-f]{2})*)"#$', packed, re.M)
    assert len(lhs) == len(rhs) == 1, name
    upper, values = lhs[0]
    values = [int(value) for value in values.split(",")]
    assert len(values) == int(upper) + 1
    encoded = bytes(int(value, 16) for value in re.findall(r"\\x([0-9a-f]{2})", rhs[0]))
    width = 4 if name == "base" else 2
    assert len(encoded) == width * len(values), name
    actual = list(struct.unpack("<" + ("i" if width == 4 else "h") * len(values), encoded))
    assert actual == values, name
def accept(text):
    starts = list(re.finditer(r"^alex_accept = ", text, re.M))
    assert len(starts) == 1
    # Every checked grammar has an authored footer. Its following LINE pragma
    # marks the end of the acceptance array even when user predicates span
    # several lines. Compare the entire array, not only its first line.
    rest = text[starts[0].start():]
    ends = list(re.finditer(r"^\{-# LINE ", rest, re.M))
    assert ends
    return rest[:ends[0].start()]

assert accept(plain) == accept(packed)
print("alex: fresh portable/GHC DFA tables and acceptance actions agree", file=sys.stderr)
