"""Remove shipped compiler artifacts and bind the construction profile's tools."""
import json
from pathlib import Path
import shutil
import sys

root = Path(sys.argv[1])
compiler = sys.argv[2]
hugs = sys.argv[3]


def replace(name, before, after):
    path = root / name
    text = path.read_text()
    if text.count(before) != 1:
        raise ValueError((name, before, "unexpected source anchor"))
    path.write_text(text.replace(before, after))


# No shipped compiler C, serialized base package or web compiler is an input.
# This profile qualifies its compiler by self-recompilation, not by executing
# or retaining the release's generated compiler artifacts.
shutil.rmtree(root / "generated")
for name in ("mhs-embed.js", "mhs-embed.wasm"):
    (root / "web-mhs" / name).unlink()
(root / "src/runtime/MachDeps.h").unlink()

replace("src/MicroHs/Compile.hs", 'fromMaybe "cpphs" mcpphs',
        'fromMaybe ' + json.dumps(hugs + "/bin/cpphs-hugs") + ' mcpphs')
replace("src/MicroHs/Compile.hs", 'fromMaybe "hsc2hs" mhsc2hs',
        'fromMaybe ' + json.dumps(hugs + "/bin/hsc2hs-hugs") + ' mhsc2hs')
replace("src/MicroHs/Compile.hs", 'args = mhsDefines ++ mhsIncludes ++ cppArgs flags',
        'args = mhsDefines ++ mhsIncludes ++ cppArgs flags ++\n'
        '             ["--cflag=" ++ arg | arg <- cppArgs flags, take 2 arg == "-D"]')

# Keep the native GNU compiler profiles. Public TCC/Emscripten/Windows profiles
# need their own declared providers and remain explicitly tracked on #495.
path = root / "mhs.conf.in"
text = path.read_text()
sections = {}
name = None
for line in text.splitlines(keepends=True):
    if line.startswith("["):
        name = line.strip()[1:-1]
        sections[name] = []
    if name is not None:
        sections[name].append(line)
selected = ["mhs", "unix", "unix_lto", "unix_x86", "debug", "environment"]
if any(name not in sections for name in selected):
    raise ValueError("unexpected upstream target configuration")
text = "".join("".join(sections[name]) for name in selected)
if text.count('cc = "cc"') != 4:
    raise ValueError("unexpected native compiler count")
text = text.replace('cc = "cc"', 'cc = ' + json.dumps(compiler + "/bin/gcc"))
text = text.replace('-w -Wall', '-Wall')
text = text.replace('$MHSPKG:$HOME/.mcabal-user/mhs-$VERSION', '$MHSPKG')
path.write_text(text)
