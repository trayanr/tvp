"""Independent native-GHC wire oracle for the x86_64 construction profile."""
from pathlib import Path
import struct


def signed(value):
    return value.to_bytes(8, "big", signed=True)


def integer(value):
    if -(1 << 63) <= value < (1 << 63):
        return b"\x00" + signed(value)
    magnitude, limbs = abs(value), []
    while magnitude:
        magnitude, limb = divmod(magnitude, 1 << 64)
        limbs.append(limb.to_bytes(8, "little"))
    return (b"\x01" + signed(len(limbs) if value > 0 else -len(limbs))
            + signed(len(limbs) * 8) + b"".join(limbs))


def exact(filename, expected):
    actual = Path(filename).read_bytes()
    assert actual == expected, (filename, actual.hex(), expected.hex())


large = (1 << 128) + (1 << 64) + 0x1234
values = [-(1 << 63), -1, 0, 1, (1 << 63) - 1, 1 << 64, large, -(1 << 64), -large]
exact("signed-widths.bin", struct.pack(">bhi", -1, -32768, -2147483648))
exact("integer-sequence.bin", b"".join(map(integer, values)))
body = b"".join(b"\x01" + signed(i) for i in [0, 1, 0, 2]) + b"\x00"
entries = [b"alpha", b"\x80\xff", b""]
dictionary = signed(len(entries)) + b"".join(signed(len(s)) + s for s in entries)
exact("faststring-dictionary.bin", (0x1FACE).to_bytes(4, "big")
      + signed(4 + 8 + len(body)) + body + dictionary)
print("ghc-bootstrap-binary-ok")
