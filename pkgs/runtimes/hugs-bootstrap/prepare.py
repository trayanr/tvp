"""Bind the deliberate bootstrap library set and fail on incomplete conversion."""
from pathlib import Path
import json
import sys

root = Path(sys.argv[1])
coreutils = sys.argv[2]
packages = sys.argv[3]
compiler = sys.argv[4]


def replace(path, before, after):
    path = root / path
    data = path.read_text()
    if before not in data:
        raise ValueError((str(path), before))
    path.write_text(data.replace(before, after))


# These precompiled Windows/.NET examples are neither construction inputs nor
# installed Linux interfaces. Remove them before running upstream build logic.
for name in ("dotnet/examples/callin/print.dll", "dotnet/examples/delegate/ui.dll"):
    path = root / name
    if path.read_bytes()[:2] != b"MZ":
        raise ValueError((name, "unexpected binary example identity"))
    path.unlink()

for name in ("configure", "libraries/Makefile.in", "demos/Makefile.in"):
    path = root / name
    path.write_text(path.read_text().replace("/bin/cp", coreutils + "/bin/cp").replace("/bin/rm", coreutils + "/bin/rm"))

replace("configure", '.:{Home}/lib/hugs/packages/*:/usr/local/lib/hugs/packages/*:{Hugs}/packages/*', '.:{Hugs}/packages/*')
replace("libraries/Makefile.in", "runhugs $(hugsdir)", "$(bindir)/runhugs $(hugsdir)")
replace("libraries/Makefile.in", "runhugs -98 $(hugsdir)", "$(bindir)/runhugs -98 $(hugsdir)")
replace("libraries/tools/make_bootlib", "tmpdir_root=/tmp", 'tmpdir_root="${TMPDIR:?}"')
replace("libraries/tools/make_bootlib", 'trap "rm -rf $tmpdir; exit 0" 0 1 2 3 15', 'trap \'result=$?; rm -rf "$tmpdir"; exit "$result"\' 0')
replace("libraries/tools/make_bootlib", "#!/bin/sh\n", "#!/bin/sh\nset -e\nset -o pipefail\n")
replace("libraries/tools/make_bootlib", 'cp "$1" $cpp_input', 'sed \'1s/^#!.*$//\' "$1" > "$cpp_input"')
replace("libraries/tools/make_bootlib", "| grep -v '^#' | cat -s", "| sed '/^#/d' | cat -s")
# A declared absolute compiler must not pass through this old base library's
# findExecutable, which blindly prefixes PATH even for absolute names.
replace("hsc2hs/Main.hs", 'default_compiler = "gcc"',
        'default_compiler = ' + json.dumps(compiler + "/bin/gcc"))
replace("hsc2hs/Main.hs",
        '        []  -> do\n\t    mb_path <- findExecutable default_compiler\n\t    case mb_path of\n\t\tNothing -> die ("Can\'t find "++default_compiler++"\\n")\n\t\tJust path -> return path\n',
        '        [] -> return default_compiler\n')
replace("libraries/tools/convert_libraries", "#!/bin/sh\n", "#!/bin/sh\nset -e\n")
path = root / "libraries/tools/convert_libraries"
data = path.read_text()
lines = [line for line in data.splitlines() if line.startswith('packages="')]
if len(lines) != 1:
    raise ValueError("unexpected bundled package selection")
data = data.replace(lines[0], 'packages="' + packages + '"')
data = data.replace('else\techo "Skipping $pkg package"', 'else\techo "Required bootstrap package failed: $pkg" >&2; exit 1')
if "Skipping $pkg" in data:
    raise ValueError("unhandled package-failure suppression")
path.write_text(data)
replace("src/Makefile.in", "date +'%B %Y'", 'date -u -d "@$$SOURCE_DATE_EPOCH" +\'%B %Y\'')
replace("src/Makefile.in", "date +'%Y%m%d'", 'date -u -d "@$$SOURCE_DATE_EPOCH" +\'%Y%m%d\'')
