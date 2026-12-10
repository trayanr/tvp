"""GHC -F fixture: ensure rawSystem keeps path/argument-vector boundaries."""
from pathlib import Path
import sys

# GHC's actual -F contract: original input name, input file, output file.
assert len(sys.argv) == 4, sys.argv
original, source, output = sys.argv[1:]
assert original == 'source with $dollar;quote\' and spaces.hs', original
Path(output).write_bytes(Path(source).read_bytes())
Path('argv-preserved').write_text('ok\n')
