import hashlib
from pathlib import Path, PurePosixPath
import sys
import tarfile

archive, artifact, installed, version, manual = sys.argv[1:]
roles = {
    "shellcheck": Path("bin/shellcheck"),
    "LICENSE.txt": Path("share/licenses/shellcheck/LICENSE.txt"),
    "README.txt": Path("share/doc/shellcheck/README.txt"),
}
if manual != "-":
    roles[manual] = Path("share/man/man1/shellcheck.1")
found = set()
with tarfile.open(archive, "r:xz") as source:
    for member in source:
        if member.isdir():
            continue
        assert member.isfile(), member.name
        relative = PurePosixPath(member.name).relative_to(f"shellcheck-v{version}")
        name = str(relative)
        assert name in roles and name not in found, name
        found.add(name)
        with source.extractfile(member) as stream:
            expected = hashlib.file_digest(stream, "sha256").digest()
        for root in (Path(artifact), Path(installed)):
            path = root / roles[name]
            assert not path.is_symlink(), path
            with path.open("rb") as stream:
                assert hashlib.file_digest(stream, "sha256").digest() == expected, path
assert found == roles.keys()
for root in (Path(artifact), Path(installed)):
    actual = {p.relative_to(root) for p in root.rglob("*") if p.is_file() or p.is_symlink()}
    assert actual == set(roles.values()), actual
print("payload-preserved")
