import hashlib
import os
from pathlib import Path, PurePosixPath
import stat
import subprocess
import sys
import zipfile

archive, artifact, installed, loader, patchelf = sys.argv[1:]
artifact, installed = Path(artifact), Path(installed)
original = set()
hosts = set()

def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").digest()

with zipfile.ZipFile(archive) as source:
    for member in source.infolist():
        if member.is_dir():
            continue
        path = PurePosixPath(member.filename)
        assert path.parts[0] == "dart-sdk" and ".." not in path.parts, path
        relative = Path(*path.parts[1:])
        assert relative not in original, relative
        original.add(relative)
        if stat.S_ISLNK(member.external_attr >> 16):
            for root in (artifact, installed):
                assert os.readlink(root / relative) == source.read(member).decode(), relative
            continue
        with source.open(member) as stream:
            prefix = stream.read(4)
            stream.seek(0)
            expected = hashlib.file_digest(stream, "sha256").digest()
        assert not (artifact / relative).is_symlink(), relative
        assert not (installed / relative).is_symlink(), relative
        assert digest(artifact / relative) == expected, relative
        if relative.parent in (Path("bin"), Path("bin/utils")) and prefix == b"\x7fELF":
            hosts.add(relative)
            assert os.access(installed / relative, os.X_OK), relative
            interpreter = subprocess.check_output(
                [patchelf, "--print-interpreter", str(installed / relative)], text=True
            ).strip()
            assert interpreter == loader, (relative, interpreter)
        else:
            # Includes ELF AOT snapshot containers, compiler platforms, DevTools
            # web assets, headers and libraries: none are host fixup inputs.
            assert digest(installed / relative) == expected, relative

def files(root):
    return {p.relative_to(root) for p in root.rglob("*") if p.is_file() or p.is_symlink()}

assert files(artifact) == original
assert files(installed) == original
assert Path("bin/dart") in hosts and Path("bin/dartaotruntime") in hosts
assert Path("bin/resources/devtools/index.html") in original
assert Path("version") in original and Path("revision") in original
print("payload-preserved")
