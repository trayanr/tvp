"""Verify the authored public source inventory for construction Parsec2.1.0.1."""
import json
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
manifest = json.loads(Path(sys.argv[3]).read_text())
cabal = (root / "parsec.cabal").read_text()
if re.search(r"^version:\s*(\S+)", cabal, re.M | re.I).group(1) != version:
    raise ValueError("unexpected upstream source version")
if manifest["version"] != version:
    raise ValueError("unreviewed Parsec source era")
source = root / manifest["root"]
actual = sorted(str(p.relative_to(source)) for p in (source / "Text").rglob("*.hs"))
library = cabal.split("test-suite", 1)[0]
public = sorted(set(re.findall(r"^\s+(Text\.[\w.]+)\s*,?\s*$", library, re.M)))
if actual != manifest["files"] or public != sorted(manifest["public"]):
    raise ValueError("unexpected complete public module inventory")
for replacement in manifest["sourceReplacements"]:
    path = source / replacement["file"]
    text = path.read_text()
    if text.count(replacement["before"]) != 1:
        raise ValueError("unexpected source compatibility anchor")
    path.write_text(text.replace(replacement["before"], replacement["after"]))
(root / "modules.list").write_text("".join(str((Path(manifest["root"]) / p)) + "\n" for p in actual))
