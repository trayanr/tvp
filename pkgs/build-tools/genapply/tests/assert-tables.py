"""Check actual indexed RTS entry and pointer-bitmap interfaces."""
from pathlib import Path
import re
import sys

reference = Path(sys.argv[1])
text = Path('AutoApply.hc').read_text()
expected = {
    'n': (1, 1), 'p': (1, 0), 'f': (1, 1), 'd': (1, 1), 'l': (1, 1),
    'nn': (2, 3), 'np': (2, 1), 'pn': (2, 2), 'pp': (2, 0),
    'nnn': (3, 7), 'nnp': (3, 3), 'npn': (3, 5), 'npp': (3, 1),
    'pnn': (3, 6), 'pnp': (3, 2), 'ppn': (3, 4), 'ppp': (3, 0),
    'pppp': (4, 0), 'ppppp': (5, 0), 'pppppp': (6, 0),
    'ppppppp': (7, 0), 'pppppppp': (8, 0),
}
assert re.findall(r'^IF_\(stg_ap_stk_(\w+)\)', text, re.M) == list(expected)
assert re.findall(r'^IF_\(stg_stk_save_(\w+)\)', text, re.M) == list(expected)

for name in expected:
    stack = re.search(r'IF_\(stg_ap_stk_' + name + r'\)\s*\{([^{}]+)\}', text)[1]
    save = re.search(r'IF_\(stg_stk_save_' + name + r'\)\s*\{([^{}]+)\}', text)[1]
    # Neither qualified x86_64 profile has argument registers: registered R1
    # is the closure pointer and must never be treated as an argument slot.
    assert re.sub(r'\s+', '', stack) == 'FB_Sp+=0;JMP_(GET_ENTRY(R1.cl));FE_', name
    assert re.sub(r'\s+', '', save) == (
        'FB_Sp-=3;Sp[2]=R1.w;Sp[1]=0;Sp[0]=(W_)&stg_gc_fun_info;'
        'JMP_(stg_gc_noregs);FE_'), name

tables = re.findall(r'^(?:StgFun \*|StgWord )(stg_\w+)\[\] = \{', text, re.M)
assert tables == ['stg_ap_stack_entries', 'stg_stack_save_entries', 'stg_arg_bitmaps']
for table, prefix in [('stg_ap_stack_entries', 'stg_ap_stk_'),
                      ('stg_stack_save_entries', 'stg_stk_save_')]:
    body = re.search(r'\b' + table + r'\[\] = \{(.*?)\};', text, re.S)[1]
    assert re.findall(r'\[ARG_(\w+)\]\s+(\w+),', body) == [
        (name.upper(), prefix + name) for name in expected
    ]
body = re.search(r'\bstg_arg_bitmaps\[\] = \{(.*?)\};', text, re.S)[1]
assert re.findall(r'\[ARG_(\w+)\]\s+MK_SMALL_BITMAP\((\d+),(\d+)\),', body) == [
    (name.upper(), str(words), str(bitmap)) for name, (words, bitmap) in expected.items()
]

# Resolve public index names against the actual installed historical header,
# and check that all three generated tables match its declared interfaces.
header = (reference / 'StgFun.h').read_text()
indices = dict(re.findall(r'^#define\s+ARG_(\w+)\s+(\d+)\s*$', header, re.M))
assert [int(indices[name.upper()]) for name in expected] == [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 15, 16, 17, 18, 19, 20, 21, 22,
    23, 24, 25, 26, 27,
]
apply = (reference / 'Apply.h').read_text()
for declaration in ('extern StgFun * stg_ap_stack_entries[];',
                    'extern StgFun * stg_stack_save_entries[];',
                    'extern StgWord stg_arg_bitmaps[];'):
    assert declaration in apply
assert '#define BUILD_PAP(m,n,f)' in apply and '#define NEW_PAP(m,n,f)' in apply
print('genapply-tables-ok')
