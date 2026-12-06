"""Load every shipped GNU/Linux x86_64 JNI interface without fallback."""

from pathlib import Path
import subprocess
import sys
import zipfile


libraries, java, fixture = map(Path, sys.argv[1:])
interfaces = (
    (
        "native-platform-linux-amd64-[0-9]*.jar",
        "net/rubygrapefruit/platform/linux-amd64/libnative-platform.so",
    ),
    (
        "native-platform-linux-amd64-ncurses5-*.jar",
        "net/rubygrapefruit/platform/linux-amd64-ncurses5/libnative-platform-curses.so",
    ),
    (
        "native-platform-linux-amd64-ncurses6-*.jar",
        "net/rubygrapefruit/platform/linux-amd64-ncurses6/libnative-platform-curses.so",
    ),
    (
        "gradle-fileevents-*.jar",
        "net/rubygrapefruit/platform/x86_64-linux-gnu/libgradle-fileevents.so",
    ),
)
for index, (pattern, member) in enumerate(interfaces):
    archives = list(libraries.glob(pattern))
    assert len(archives) == 1, (pattern, archives)
    target = Path(f"native-interface-{index}.so").resolve()
    with zipfile.ZipFile(archives[0]) as archive:
        target.write_bytes(archive.read(member))
    subprocess.run(
        [str(java), "--class-path", f"{libraries}/*", str(fixture), str(target)],
        check=True,
    )
print("native-libraries", end="")
