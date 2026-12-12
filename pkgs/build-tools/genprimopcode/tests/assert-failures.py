"""Exercise the installed program's real CLI, parser and semantic failures."""
from pathlib import Path
import subprocess
import sys

program = sys.argv[1]
fixture = Path('fixture.txt').read_text()
modes = ['--data-decl', '--has-side-effects', '--out-of-line', '--commutable',
         '--needs-wrapper', '--can-fail', '--strictness', '--usage',
         '--primop-primop-info', '--primop-tag', '--primop-list',
         '--make-haskell-wrappers', '--make-latex-doc']

def rejected(label, args, data, message):
    print('genprimopcode: reject ' + label, file=sys.stderr)
    child = subprocess.run([program, *args], input=data, text=True, capture_output=True)
    assert child.returncode != 0, (label, child.stdout, child.stderr)
    assert message in child.stderr, (label, child.stderr)
    return child

for args in ([], ['--version'], ['--help'], ['--unknown'], ['--data-decl', '--primop-tag']):
    child = rejected('invalid command arguments ' + repr(args), args, fixture,
                     'usage: genprimopcode command < primops.txt > ...')
    assert not child.stdout
    assert all(mode in child.stderr for mode in modes), child.stderr
rejected('malformed initial grammar', ['--data-decl'], 'not_defaults\n', 'parse error at ')
rejected('missing terminal marker', ['--data-decl'], fixture.replace('thats_all_folks', ''),
         'parse error at ')
rejected('duplicate default attribute', ['--data-decl'],
         fixture.replace('  has_side_effects = False\n',
                         '  has_side_effects = False\n  has_side_effects = True\n'),
         'non-unique default attribute names:')
rejected('override without a default', ['--data-decl'],
         fixture.replace('with commutable = True', 'with unknown_flag = True commutable = True'),
         'attribute names are non-unique or have no default in\ninfo for primop AddOp')
rejected('duplicate override', ['--data-decl'],
         fixture.replace('usage = {singleUse}', 'usage = {singleUse} usage = {again}'),
         'attribute names are non-unique or have no default in\ninfo for primop AddOp')
rejected('category/type mismatch', ['--data-decl'],
         fixture.replace('Compare Int# -> Int# -> Bool', 'Compare Int# -> Word# -> Bool'),
         "type of primop EqOp doesn't make sense w.r.t category Compare")
rejected('missing requested attribute default', ['--usage'],
         fixture.replace('  usage = {defaultUse}\n', '').replace(' usage = {singleUse}', ''),
         'gen_switch_from: usage')
rejected('unsupported primitive info type', ['--primop-primop-info'],
         fixture.replace('a -> State# s -> (# State# s,a #)', 'Opaque# -> Opaque#'),
         "ppType: can't handle:")
# Upstream's terminal marker ends the grammar; it deliberately does not require EOF.
normal = subprocess.run([program, '--data-decl'], input=fixture, text=True,
                        capture_output=True, check=True)
trailing = subprocess.run([program, '--data-decl'], input=fixture + '\nignored trailing data\n',
                          text=True, capture_output=True, check=True)
assert normal.stdout == trailing.stdout
print('genprimopcode-failures-ok')
