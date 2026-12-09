"""Small independent POSIX fixtures for the installed Directory interface."""
import os
from pathlib import Path
import stat
import sys

root = Path("fixtures")
mode = sys.argv[1]
if mode == "setup":
    root.mkdir()
    for name in ("minus-one", "epoch", "future", "sp ace'λ", "backslash\\", "regular",
                 "rename-source", "unreadable", "permissions-file", ".hidden"):
        (root / name).write_bytes(b"payload\n")
    for name in ("directory", "timed-directory", "permissions-directory"):
        (root / name).mkdir()
    os.mkfifo(root / "named-pipe")
    os.symlink("future", root / "link-future")
    os.symlink("directory", root / "link-directory")
    os.symlink("absent", root / "dangling")
    os.symlink("loop", root / "loop")
    os.link(root / "minus-one", root / "hard-minus-one")
    os.chmod(root / "unreadable", 0)
    os.chmod(root / "permissions-file", 0o640)
    os.chmod(root / "permissions-directory", 0o750)
    for name, seconds, nanos in (
        ("minus-one", -1, 0), ("epoch", 0, 0),
        ("future", 2147483648, 987654321),
        ("sp ace'λ", 1234567890, 123456789),
        ("backslash\\", 1234567890, 0),
        ("timed-directory", 2147483648, 0),
    ):
        value = seconds * 1_000_000_000 + nanos
        os.utime(root / name, ns=(value, value))
        assert os.stat(root / name).st_mtime_ns == value, name
    def effective(path, is_directory):
        x = os.access(path, os.X_OK)
        values = (os.access(path, os.R_OK), os.access(path, os.W_OK),
                  not is_directory and x, is_directory and x)
        return "[" + ",".join("True" if x else "False" for x in values) + "]\n"
    (root / "expected-permissions-file").write_text(
        effective(root / "permissions-file", False))
    (root / "expected-permissions-directory").write_text(
        effective(root / "permissions-directory", True))
elif mode == "paths":
    assert (root / "directory").is_dir()
    moved = root / "link-directory-renamed"
    assert moved.is_symlink() and os.readlink(moved) == "directory"
    assert not (root / "link-directory").is_symlink()
    assert (root / "regular").is_file()
    assert not (root / "rename-target").exists()
    assert not (root / "created-directory").exists()
    assert not (root / "renamed-directory").exists()
elif mode == "permissions":
    assert stat.S_IMODE(os.stat(root / "permissions-file").st_mode) == 0o540
    assert stat.S_IMODE(os.stat(root / "permissions-directory").st_mode) == 0o550
    assert not (root / "absent").exists()
else:
    raise ValueError(mode)
