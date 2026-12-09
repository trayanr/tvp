"""Match generated compiler tables to every primop in the actual GHC input."""
from pathlib import Path
import re

text = Path('primops.txt').read_text()
entries = re.findall(r'^[ \t]*primop\s+(\w+)\s+"([^"\n]+)"', text, re.M)
assert len(entries) > 250, len(entries)
constructors = [cons for cons, _ in entries]
assert len(constructors) == len(set(constructors))
assert 'IntAddOp' in constructors and 'CharEqOp' in constructors and 'NewBCOOp' in constructors
# The configured selected native GCC on this qualified profile has 64-bit words.
# Verify the observed preprocessor result, not a hand-edited primop table.
macros = Path('target-macros.txt').read_text()
width = int(re.search(r'^#define __SIZEOF_POINTER__ (\d+)$', macros, re.M)[1]) * 8
assert width in (32, 64), width
assert ('Int64ToIntegerOp' in constructors) == (width < 64)
assert 'Int32ToIntegerOp' not in constructors

decl = Path('data-decl.out').read_text()
assert decl.startswith('data PrimOp\n')
assert re.findall(r'^   [=|] (\w+)$', decl, re.M) == constructors
listed = Path('primop-list.out').read_text()
assert listed == '   [' + '\n   , '.join(constructors) + '\n   ]\n'
tags = Path('primop-tag.out').read_text()
assert tags.startswith('maxPrimOpTag = ' + str(len(entries)) + ' :: Int\n')
assert re.findall(r'^tagOf_PrimOp (\w+) = _ILIT\((\d+)\) :: FastInt$', tags, re.M) == [
    (cons, str(index)) for index, cons in enumerate(constructors, 1)
]
info = Path('primop-primop-info.out').read_text()
assert re.findall(r'^primOpInfo (\w+) = ', info, re.M) == constructors
assert 'primOpInfo IntAddOp = mkDyadic FSLIT("+#") intPrimTy\n' in info
assert 'primOpInfo CharEqOp = mkCompare FSLIT("eqChar#") charPrimTy\n' in info
wrappers = Path('make-haskell-wrappers.out').read_text()
excluded = {'seq#', 'tagToEnum#', 'par#', 'parGlobal#', 'parLocal#', 'parAt#',
            'parAtAbs#', 'parAtRel#', 'parAtForNow#'}
expected = [name if name[0].islower() else '(' + name + ')'
            for _, name in entries if name not in excluded]
assert re.findall(r'^\{-# NOINLINE (.+) #-\}$', wrappers, re.M) == expected
assert '(+#) a1 a2 = (GHC.Prim.+#) a1 a2\n' in wrappers
print('genprimopcode-reference-ok')
