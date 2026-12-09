"""Inventory complete authored GenApply and actual selected C target facts."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
profile = sys.argv[3]
compiler = sys.argv[4]
assert version == '6.2.2'
assert profile in ('registered', 'unregistered')
assert Path(compiler).is_absolute()
assert (root / 'ghc/VERSION').read_text().strip() == (
    'The Glasgow Haskell Compiler, version ' + version
)
source = root / 'ghc/utils/genapply'
actual = sorted(p.name for p in source.iterdir() if p.is_file())
assert actual == ['GenApply.hs', 'Makefile'], actual
text = (source / 'GenApply.hs').read_text()
assert '__GLASGOW_HASKELL__' not in text
assert 'import Prelude hiding ((<>))' in text
assert 'import Text.PrettyPrint' in text
assert '#include "../../includes/config.h"' in text
assert '#include "../../includes/MachRegs.h"' in text


def argument_types(name):
    match = re.search(r'^' + name + r'\s*=\s*\[(.*?)^\s*\]\s*$', text, re.M | re.S)
    assert match is not None, name
    values = re.findall(r'\[([NPVFDL,\s]+)\]', match.group(1))
    return [''.join(value.split()).split(',') for value in values]


apply_types = argument_types('applyTypes')
stack_types = argument_types('stackApplyTypes')
assert len(apply_types) == 14 and len(stack_types) == 22
assert {arg for args in apply_types for arg in args} == set('NPVFDL')
assert all('V' not in args for args in stack_types)
for expression in (
    'map genApply applyTypes', 'map genStackFns stackApplyTypes',
    'genStackApplyArray stackApplyTypes', 'genStackSaveArray stackApplyTypes',
    'genBitmapArray stackApplyTypes',
):
    assert expression in text, expression

header = root / 'ghc/includes/MachRegs.h'
header_text = header.read_text()
assert '#if x86_64_TARGET_ARCH' in header_text
assert '#ifndef NO_REGS' in header_text
assert '#define MAX_REAL_VANILLA_REG 1' in header_text
config_path = root / 'ghc/includes/config.h'
config_text = config_path.read_text()
facts = {
    name: int(value)
    for name, value in re.findall(r'^#define\s+(\w+)\s+(\d+)\s*$', config_text, re.M)
}
assert facts['TVP_PROBE_X86_64_LINUX_LP64'] == 1
assert facts['x86_64_TARGET_ARCH'] == 1
# Only this actual platform is qualified; values still come from sizeof in C.
assert facts['SIZEOF_DOUBLE'] == facts['SIZEOF_VOID_P'] == 8
assert facts['TVP_PROBE_NO_REGS'] == int(profile == 'unregistered')
registers = {
    kind: facts['TVP_PROBE_MAX_REAL_' + kind + '_REG']
    for kind in ('VANILLA', 'FLOAT', 'DOUBLE', 'LONG')
}
assert registers == {
    'VANILLA': 0 if profile == 'unregistered' else 1,
    'FLOAT': 0, 'DOUBLE': 0, 'LONG': 0,
}
assert not re.search(r'^\s*#\s*define\s+MAX_REAL_', config_text, re.M)
raw = root / 'compiler-raw'
raw.mkdir()
shutil.copyfile(source / 'GenApply.hs', raw / 'Main.hs')
(root / 'source-inventory.json').write_text(json.dumps({
    'catalogueVersion': version,
    'versionIdentity': 'ghc-source-bundle',
    'sourceBundle': 'ghc-' + version,
    'authoredSourceFiles': actual,
    'authoredSourceSha256': {
        name: hashlib.sha256((source / name).read_bytes()).hexdigest()
        for name in actual
    },
    'compilerModules': ['Main.hs'],
    'profile': profile,
    'configuration': {
        'target': 'x86_64-linux-lp64',
        'compiler': compiler,
        'sizeofDouble': facts['SIZEOF_DOUBLE'],
        'sizeofVoidPointer': facts['SIZEOF_VOID_P'],
        'noRegs': bool(facts['TVP_PROBE_NO_REGS']),
        'registerMaxima': registers,
        'configSha256': hashlib.sha256(config_path.read_bytes()).hexdigest(),
        'machRegsSha256': hashlib.sha256(header.read_bytes()).hexdigest(),
        'realRegisterMacrosOverridden': False,
    },
    'argumentRepresentations': ['N', 'P', 'V', 'F', 'D', 'L'],
    'applyTypes': apply_types,
    'stackApplyTypes': stack_types,
    'applyEntryCount': len(apply_types),
    'stackApplyEntryCount': len(stack_types),
    'stackSaveEntryCount': len(stack_types),
    'indexedTables': [
        'stg_ap_stack_entries', 'stg_stack_save_entries', 'stg_arg_bitmaps',
    ],
    'standaloneVersionCommand': False,
}, indent=2) + '\n')
