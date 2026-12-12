"""Inventory every public module in the qualified mtl source profile."""
from pathlib import Path
import sys

root = Path(sys.argv[1])
expected = {
    'Control/Monad/Accum.hs',
    'Control/Monad/Cont.hs',
    'Control/Monad/Cont/Class.hs',
    'Control/Monad/Error/Class.hs',
    'Control/Monad/Except.hs',
    'Control/Monad/Identity.hs',
    'Control/Monad/RWS.hs',
    'Control/Monad/RWS/Class.hs',
    'Control/Monad/RWS/CPS.hs',
    'Control/Monad/RWS/Lazy.hs',
    'Control/Monad/RWS/Strict.hs',
    'Control/Monad/Reader.hs',
    'Control/Monad/Reader/Class.hs',
    'Control/Monad/Select.hs',
    'Control/Monad/State.hs',
    'Control/Monad/State/Class.hs',
    'Control/Monad/State/Lazy.hs',
    'Control/Monad/State/Strict.hs',
    'Control/Monad/Trans.hs',
    'Control/Monad/Writer.hs',
    'Control/Monad/Writer/Class.hs',
    'Control/Monad/Writer/CPS.hs',
    'Control/Monad/Writer/Lazy.hs',
    'Control/Monad/Writer/Strict.hs',
}
actual = {str(p.relative_to(root)) for p in (root / 'Control').rglob('*.hs')}
if actual != expected:
    raise ValueError('unexpected public mtl module inventory')
(root / 'modules.list').write_text('\n'.join(sorted(actual)) + '\n')
