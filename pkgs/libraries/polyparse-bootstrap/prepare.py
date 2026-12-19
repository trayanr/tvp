"""Prepare every module for the declared MicroHs API, without running a compiler."""
from pathlib import Path
import sys

root = Path(sys.argv[1])
path = root / "src/Text/Parse/ByteString.hs"
data = path.read_text()
before = '''                                     case BS.readInteger bs of
                                     Just (i, bs') -> Success bs' i
                                     Nothing -> error "XXX Can't happen"'''
after = '''#ifdef __MHS__
                                     case runParser parseDec bs of
                                     (Right i, bs') -> Success bs' i
                                     (Left _, _) -> error "XXX Can't happen"
#else
''' + before + '''
#endif'''
if data.count(before) != 1:
    raise ValueError("unexpected ByteString integer implementation")
path.write_text(data.replace(before, after))

modules = sorted((root / "src").rglob("*.hs"))
if len(modules) != 18:
    raise ValueError("unexpected upstream module inventory")
cpp = []
for path in modules:
    lines = path.read_text().splitlines()
    if any(line.startswith("#") for line in lines):
        # Traditional C preprocessing joins these; do not corrupt Haskell code.
        if any(line.endswith("\\") for line in lines):
            raise ValueError((str(path), "trailing backslash before CPP"))
        cpp.append(str(path.relative_to(root)))
(root / "cpp-files.list").write_text("\n".join(cpp) + "\n")
(root / "modules.list").write_text("\n".join(str(p.relative_to(root / "src")) for p in modules) + "\n")
