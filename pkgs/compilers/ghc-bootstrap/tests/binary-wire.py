"""Independent byte-level oracle for the installed GHC 6.2.2 Binary consumer."""

import pathlib
import struct
import sys


word_bytes = struct.calcsize("P")
bits = word_bytes * 8
base = 1 << bits
low, high = -(1 << (bits - 1)), (1 << (bits - 1)) - 1
positive = (1 << (2 * bits)) + (1 << bits) + 0x1234
integers = [low, -1, 0, 1, high, base, positive, -base, -positive]


def signed_int(value):
    # Binary Int is big endian; GMP limb *payloads* use native endian.
    return value.to_bytes(word_bytes, "big", signed=True)


def integer_wire(value):
    if low <= value <= high:
        return b"\x00" + signed_int(value)
    magnitude = abs(value)
    limbs = []
    while magnitude:
        magnitude, limb = divmod(magnitude, base)
        limbs.append(limb.to_bytes(word_bytes, sys.byteorder))
    count = len(limbs) if value >= 0 else -len(limbs)
    payload = b"".join(limbs)
    return b"\x01" + signed_int(count) + signed_int(len(payload)) + payload


def exact(filename, expected):
    actual = pathlib.Path(filename).read_bytes()
    if actual != expected:
        raise AssertionError(f"{filename}: got {actual.hex()}, expected {expected.hex()}")


for index, value in enumerate(integers):
    exact(f"integer-wire-{index}.bin", integer_wire(value))
exact("signed-widths.bin", struct.pack(">bhi", -1, -32768, -2147483648))
exact("integer-sequence.bin", b"".join(map(integer_wire, integers)))
exact("all-bytes.bin", bytes(range(256)))
exact("file-bytes.bin", bytes(range(256)))
exact("written-prefix.bin", bytes(range(17)))
exact(
    "integer-with-padding.bin",
    b"\x01" + signed_int(1) + signed_int(2 * word_bytes)
    + (123).to_bytes(word_bytes, sys.byteorder) + b"\xff" * word_bytes + b"\x2a",
)

# The first Int after magic points over a tagged [FastString] body to its
# dictionary. Repeated strings share the same index and appear once there.
indices = [0, 1, 0, 2]
body = b"".join(b"\x01" + signed_int(index) for index in indices) + b"\x00"
entries = [b"alpha", b"\x80\xff", b""]
dictionary = signed_int(len(entries)) + b"".join(signed_int(len(s)) + s for s in entries)
dictionary_offset = 4 + word_bytes + len(body)
exact(
    "faststring-dictionary.bin",
    (0x1FACE).to_bytes(4, "big") + signed_int(dictionary_offset) + body + dictionary,
)
print("ghc-bootstrap-binary-ok")
