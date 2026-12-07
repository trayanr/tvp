#!/usr/bin/env python3
"""One named installed test combining small native cpphs feature probes.

Installed checks are executed only by automatic CI.
Usage: python3 native.py /absolute/installed/bin/cpphs /absolute/bin/readelf
"""
from datetime import datetime, timedelta, timezone
from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import tempfile


def require(condition, message):
    if not condition:
        raise AssertionError(message)


def check_clock_output(raw, before, after):
    """cpphs asks the clock separately per macro, so allow a midnight boundary."""
    lines = raw.decode("ascii").splitlines()
    require(len(lines) == 2, repr(raw))
    require(re.fullmatch(r'"\d\d [A-Z][a-z]{2} \d{4}"', lines[0]), repr(raw))
    require(re.fullmatch(r'"\d\d:\d\d:\d\d"', lines[1]), repr(raw))
    months = ("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
    def cpp_date(moment):
        return f'"{moment.day:02} {months[moment.month - 1]} {moment.year:04}"'
    require(lines[0] in {cpp_date(before), cpp_date(after)}, repr(raw))
    # Ignore subsecond precision; do not assume two clock reads are atomic.
    start = before.replace(microsecond=0)
    stop = after.replace(microsecond=0)
    current = start
    while current <= stop:
        if lines[1] == f'"{current.hour:02}:{current.minute:02}:{current.second:02}"':
            break
        current += timedelta(seconds=1)
    else:
        raise AssertionError(f"clock macro outside execution interval: {raw!r}")


def main():
    cpphs = str(Path(sys.argv[1]).resolve())
    headers = subprocess.check_output([sys.argv[2], "-W", "-l", cpphs], text=True)
    dynamic = subprocess.check_output([sys.argv[2], "-W", "-d", cpphs], text=True)
    require("GNU_RELRO" in headers, "cpphs lacks RELRO")
    stack = next(line for line in headers.splitlines() if "GNU_STACK" in line)
    require("E" not in stack.split()[-2], "cpphs requests an executable stack")
    require("BIND_NOW" in dynamic or re.search(r"\bNOW\b", dynamic), "cpphs lacks immediate binding")
    fixture_dir = Path(__file__).resolve().parent / "fixtures"
    with tempfile.TemporaryDirectory(prefix="tvp-cpphs-native-") as temp:
        work = Path(temp)
        shutil.copytree(fixture_dir, work, dirs_exist_ok=True)
        # copytree preserves the Nix-store fixture directory's read-only mode.
        work.chmod(0o700)
        def run(*args, expected_code=0):
            proc = subprocess.run([cpphs, *args], cwd=work, capture_output=True,
                                  env={**os.environ, "LC_ALL": "C", "TZ": "UTC"})
            require(proc.returncode == expected_code,
                    f"{args!r}: exit {proc.returncode}; stderr {proc.stderr!r}")
            return proc
        def compare(proc, expected_file, nonempty=False):
            require(proc.stderr == b"", repr(proc.stderr))
            expected = (work / expected_file).read_bytes()
            actual = proc.stdout
            if nonempty:
                # Preserve spaces, final newline, and every nonempty line.
                actual = b"".join(line for line in actual.splitlines(keepends=True)
                                  if line not in (b"\n", b"\r\n"))
            require(actual == expected, f"expected {expected!r}; got {actual!r}")
        compare(run("--noline", "--hashes", "-DENABLED", "-Iinclude", "macros.pp"),
                "macros.expected-nonempty", True)
        compare(run("--noline", "lexer.hs"), "lexer.expected-nonempty", True)
        compare(run("--linepragma", "location.hs"), "location.expected")
        compare(run("--noline", "--unlit", "-DVALUE=7", "literate.lhs"),
                "literate.expected-nonempty", True)
        compare(run("--noline", "--nomacro", "nomacro.pp"),
                "nomacro.expected-nonempty", True)
        missing = run("--noline", "missing.pp")
        require(missing.stdout == (work / "missing.expected").read_bytes(), repr(missing.stdout))
        require(missing.stderr == (work / "missing.expected-stderr").read_bytes(), repr(missing.stderr))
        quiet = run("--noline", "--nowarn", "missing.pp")
        compare(quiet, "missing.expected")
        failed = subprocess.run([cpphs, "--noline", "error.pp"], cwd=work, capture_output=True)
        require(failed.returncode != 0, "#error succeeded")
        require(b"#error tvp-cpphs-deliberate-error" in failed.stderr, repr(failed.stderr))
        require(b"in error.pp  at line 1 col 1" in failed.stderr, repr(failed.stderr))
        utf8 = b'value = "caf\xc3\xa9"\n'
        (work / "bytes.hs").write_bytes(utf8)
        io = run("--noline", "-Obytes.out", "bytes.hs")
        require(io.stdout == b"" and io.stderr == b"", repr(io))
        require((work / "bytes.out").read_bytes() == utf8, "UTF-8 file output changed")
        (work / "clock.pp").write_text("__DATE__\n__TIME__\n", encoding="ascii")
        before = datetime.now(timezone.utc)
        clock = run("--noline", "clock.pp")
        after = datetime.now(timezone.utc)
        require(clock.stderr == b"", repr(clock.stderr))
        check_clock_output(clock.stdout, before, after)
    print("cpphs-native-ok")


if __name__ == "__main__":
    main()
