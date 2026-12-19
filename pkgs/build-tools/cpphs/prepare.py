"""Inventory the complete pinned cpphs module profile, without compiling it."""
from pathlib import Path
import sys

root = Path(sys.argv[1])
expected = {
    'Language/Preprocessor/Cpphs.hs',
    'Language/Preprocessor/Cpphs/CppIfdef.hs',
    'Language/Preprocessor/Cpphs/HashDefine.hs',
    'Language/Preprocessor/Cpphs/MacroPass.hs',
    'Language/Preprocessor/Cpphs/Options.hs',
    'Language/Preprocessor/Cpphs/Position.hs',
    'Language/Preprocessor/Cpphs/ReadFirst.hs',
    'Language/Preprocessor/Cpphs/RunCpphs.hs',
    'Language/Preprocessor/Cpphs/SymTab.hs',
    'Language/Preprocessor/Cpphs/Tokenise.hs',
    'Language/Preprocessor/Unlit.hs',
}
actual = {str(p.relative_to(root)) for p in (root / "Language").rglob("*.hs")}
if actual != expected or not (root / "cpphs.hs").is_file():
    raise ValueError("unexpected cpphs source-module inventory")
(root / "modules.list").write_text("\n".join(sorted(actual)) + "\n")
