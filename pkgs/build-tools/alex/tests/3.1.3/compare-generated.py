"""Require complete source agreement, ignoring only source locations/blank lines."""
from pathlib import Path
import difflib
import re
import sys

skip = re.compile(r'^\s*$|^\{-# LINE \d+ "[^"]*" #-\}$|^#\s+\d+ "[^"]*"(?:\s+\d+)*$')
expected, actual = [
    [line for line in Path(name).read_text().splitlines() if not skip.match(line)]
    for name in sys.argv[1:]
]
if expected != actual:
    sys.stderr.writelines(line + '\n' for line in difflib.unified_diff(
        expected, actual, fromfile=sys.argv[1], tofile=sys.argv[2]))
    raise SystemExit('Alex3.1.3 generated source differs from its release comparison data')
