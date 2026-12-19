#!/usr/bin/env python3
"""Validate an already compiled ApiSmoke consumer; does not compile it.

Usage: python3 library.py /absolute/path/to/compiled/ApiSmoke
The parent installed-test recipe compiles ApiSmoke.hs through installed sources.
"""
from datetime import datetime, timezone
from pathlib import Path
import os
import subprocess
import sys
from importlib.util import module_from_spec, spec_from_file_location

spec = spec_from_file_location("cpphs_native_smoke", Path(__file__).with_name("native.py"))
native = module_from_spec(spec)
spec.loader.exec_module(native)
before = datetime.now(timezone.utc)
result = subprocess.run([sys.argv[1]], capture_output=True,
                        env={**os.environ, "LC_ALL": "C", "TZ": "UTC"})
after = datetime.now(timezone.utc)
native.require(result.returncode == 0, f"exit {result.returncode}: {result.stderr!r}")
native.require(result.stderr == b"", repr(result.stderr))
native.require(result.stdout.endswith(b"cpphs-library-ok\n"), repr(result.stdout))
clock = result.stdout[:-len(b"cpphs-library-ok\n")]
native.check_clock_output(clock, before, after)
print("cpphs-library-ok")
