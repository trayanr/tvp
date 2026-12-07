"""Inventory every active module in this qualified MicroHs source profile."""
from pathlib import Path
import sys

root = Path(sys.argv[1])
expected = {
    'Control/Applicative/Backwards.hs',
    'Control/Applicative/Lift.hs',
    'Control/Monad/Signatures.hs',
    'Control/Monad/Trans/Accum.hs',
    'Control/Monad/Trans/Class.hs',
    'Control/Monad/Trans/Cont.hs',
    'Control/Monad/Trans/Except.hs',
    'Control/Monad/Trans/Identity.hs',
    'Control/Monad/Trans/Maybe.hs',
    'Control/Monad/Trans/RWS.hs',
    'Control/Monad/Trans/RWS/CPS.hs',
    'Control/Monad/Trans/RWS/Lazy.hs',
    'Control/Monad/Trans/RWS/Strict.hs',
    'Control/Monad/Trans/Reader.hs',
    'Control/Monad/Trans/Select.hs',
    'Control/Monad/Trans/State.hs',
    'Control/Monad/Trans/State/Lazy.hs',
    'Control/Monad/Trans/State/Strict.hs',
    'Control/Monad/Trans/Writer.hs',
    'Control/Monad/Trans/Writer/CPS.hs',
    'Control/Monad/Trans/Writer/Lazy.hs',
    'Control/Monad/Trans/Writer/Strict.hs',
    'Data/Functor/Constant.hs',
    'Data/Functor/Reverse.hs',
}
actual = {str(p.relative_to(root)) for folder in ("Control", "Data") for p in (root / folder).rglob("*.hs")}
if actual != expected:
    raise ValueError("unexpected active transformers module inventory")
(root / "modules.list").write_text("\n".join(sorted(actual)) + "\n")
