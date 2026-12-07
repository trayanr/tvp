import os
from pathlib import Path, PurePosixPath
import sys
import xml.etree.ElementTree as ET
import zipfile

archive, artifact, installed, cli, version, package = sys.argv[1:]
artifact, installed = Path(artifact), Path(installed)
original = set()
with zipfile.ZipFile(archive) as source:
    for member in source.infolist():
        if member.is_dir():
            continue
        path = PurePosixPath(member.filename)
        assert path.parts[0] == "cmdline-tools" and ".." not in path.parts, path
        relative = Path(*path.parts[1:])
        assert relative not in original, relative
        original.add(relative)
        contents = source.read(member)
        assert (artifact / relative).read_bytes() == contents, relative
        if relative.parts[0] != "bin":
            assert (installed / relative).read_bytes() == contents, relative

def files(root):
    return {p.relative_to(root) for p in root.rglob("*") if p.is_file() or p.is_symlink()}

assert files(artifact) == original
assert files(installed) == original | {Path("package.xml"), Path("TVP-SDK-LICENSE.txt")}
assert os.readlink(installed / "bin/android") == f"{cli}/bin/android"
published = Path(package) / "bin"
commands = {path.name for path in original if path.parts[0] == "bin"}
assert {path.name for path in published.iterdir()} == commands
for name in commands:
    assert os.readlink(published / name) == str(installed / "bin" / name)
    assert os.access(published / name, os.X_OK), name
assert (installed / "lib/lint-classpath.jar").is_file()
metadata = ET.parse(installed / "package.xml")
local = next(node for node in metadata.iter() if node.tag.split("}")[-1] == "localPackage")
assert local.attrib["path"] == f"cmdline-tools;{version}"
print("payload-preserved")
