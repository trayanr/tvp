"""Relocate GLib's inlined charset.alias directory without moving ELF data."""

import os
from pathlib import Path
import sys


def vector_layout(directory):
    # GCC copies three consecutive 16-byte blocks and then copies the final
    # block over the end of the third one. The overlap is duplicated in ELF.
    return directory[:48] + directory[-16:]


output, artifact = map(Path, sys.argv[1:])
libraries = [
    path for path in (output / "lib").glob("libglib-2.0.so.*")
    if path.is_file() and not path.is_symlink()
]
if len(libraries) != 1:
    raise ValueError(f"Expected one GLib shared library, found {libraries}")

library = libraries[0]
data = library.read_bytes()
artifact_hash = os.fsencode(artifact.name.partition("-")[0])
if artifact_hash in data:
    old = os.fsencode(artifact / "lib")
    new = os.fsencode(output / "lib")
    if not data.startswith(b"\x7fELF") or len(old) != len(new) or not 48 < len(old) < 64:
        raise ValueError(f"Unexpected GLib charset alias directory layout in {library}")
    needle = vector_layout(old)
    if data.count(needle) != 1 or data.count(artifact_hash) != 1:
        raise ValueError(f"Expected one fragmented GLib charset alias directory in {library}")
    library.write_bytes(data.replace(needle, vector_layout(new)))
