"""Prepare private Happy1.19.5 templates using its original GHC CPP procedure.

This adapts Happy's Setup.lhs preprocessing, including only its line-pragma
and CVS-id munging. The canonical generator and installed templates stay intact.
"""
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

happy, ghc, destination = map(Path, sys.argv[1:])
authored = happy / "share/doc/happy/source"
shutil.copytree(happy / "share/happy", destination)
for path in [destination, *destination.rglob("*")]:
    path.chmod(path.stat().st_mode | 0o200)
matrix = [
    ("HappyTemplate", []),
    ("HappyTemplate-ghc", ["HAPPY_GHC"]),
    ("HappyTemplate-coerce", ["HAPPY_GHC", "HAPPY_COERCE"]),
    ("HappyTemplate-arrays", ["HAPPY_ARRAY"]),
    ("HappyTemplate-arrays-ghc", ["HAPPY_ARRAY", "HAPPY_GHC"]),
    ("HappyTemplate-arrays-coerce", ["HAPPY_ARRAY", "HAPPY_GHC", "HAPPY_COERCE"]),
    ("HappyTemplate-arrays-debug", ["HAPPY_ARRAY", "HAPPY_DEBUG"]),
    ("HappyTemplate-arrays-ghc-debug", ["HAPPY_ARRAY", "HAPPY_GHC", "HAPPY_DEBUG"]),
    ("HappyTemplate-arrays-coerce-debug", ["HAPPY_ARRAY", "HAPPY_GHC", "HAPPY_COERCE", "HAPPY_DEBUG"]),
]
records = []
for name, defines in matrix:
    temporary = destination / (name + ".tmp")
    subprocess.run(
        [str(ghc), "+RTS", "-K64M", "-RTS", "-o", str(temporary), "-E", "-cpp",
         "templates/GenericTemplate.hs", *["-D" + define for define in defines]],
        cwd=authored, check=True, timeout=60,
    )
    lines = []
    for line in temporary.read_text().splitlines():
        match = re.fullmatch(r'\s*#\s*(\d+)\s+("[^"\n]*")(?:\s+\S+)?\s*', line)
        if match:
            line = '{-# LINE ' + match[1] + ' ' + match[2] + ' #-}'
        elif re.match(r'^\s*(?:--\s*)?\$\s*Id\s*:', line):
            line = line.replace('$', '')
        lines.append(line)
    target = destination / name
    target.write_text('\n'.join(lines) + '\n')
    temporary.unlink()
    records.append({"template": name, "defines": defines,
                    "sha256": hashlib.sha256(target.read_bytes()).hexdigest()})
(destination / "tvp-preparation.json").write_text(json.dumps(records, indent=2) + '\n')
