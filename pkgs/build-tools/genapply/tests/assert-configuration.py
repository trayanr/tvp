"""Match observed native C facts to the complete installed source inventory."""
import hashlib
import json
from pathlib import Path
import re
import sys

package, inventory_path, compiler = sys.argv[1:]
package = Path(package)
reference = package / 'share/genapply'
inventory = json.loads(Path(inventory_path).read_text())
configuration = inventory['configuration']
observed = json.loads(Path('observed.json').read_text())
assert inventory['catalogueVersion'] == '6.2.2'
assert inventory['versionIdentity'] == 'ghc-source-bundle'
assert inventory['sourceBundle'] == 'ghc-6.2.2'
assert inventory['authoredSourceFiles'] == ['GenApply.hs', 'Makefile']
assert inventory['compilerModules'] == ['Main.hs']
assert inventory['argumentRepresentations'] == ['N', 'P', 'V', 'F', 'D', 'L']
assert inventory['applyEntryCount'] == 14
assert inventory['stackApplyEntryCount'] == inventory['stackSaveEntryCount'] == 22
assert inventory['indexedTables'] == ['stg_ap_stack_entries', 'stg_stack_save_entries', 'stg_arg_bitmaps']
assert inventory['standaloneVersionCommand'] is False
assert configuration['compiler'] == compiler
assert configuration['target'] == 'x86_64-linux-lp64'
assert configuration['realRegisterMacrosOverridden'] is False
assert observed['sizeofDouble'] == configuration['sizeofDouble'] == 8
assert observed['sizeofVoidPointer'] == configuration['sizeofVoidPointer'] == 8
assert bool(observed['noRegs']) == configuration['noRegs']
assert inventory['profile'] == ('unregistered' if observed['noRegs'] else 'registered')
assert observed['registerMaxima'] == configuration['registerMaxima'] == {
    'VANILLA': 0 if observed['noRegs'] else 1, 'FLOAT': 0, 'DOUBLE': 0, 'LONG': 0,
}
assert observed['argIndices'] == [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 15, 16, 17, 18, 19, 20, 21, 22,
    23, 24, 25, 26, 27,
]
config = (reference / 'config.h').read_bytes()
assert hashlib.sha256(config).hexdigest() == configuration['configSha256']
assert not re.search(rb'^\s*#\s*define\s+MAX_REAL_', config, re.M)
assert hashlib.sha256((reference / 'MachRegs.h').read_bytes()).hexdigest() == configuration['machRegsSha256']
assert hashlib.sha256((reference / 'MachRegs.h').read_bytes()).hexdigest() == 'f16c4c275ebf542a274d800a8452d8392dbd158c0acf6afb615e87c9c07991da'
main = (package / 'lib/genapply/compiler/Main.hs').read_text()
assert 'import Prelude hiding ((<>))' in main and 'import Text.PrettyPrint' in main
assert '__GLASGOW_HASKELL__' not in main
assert not re.search(r'^\s*#\s*include\b', main, re.M)
assert 'MAX_REAL_' not in main and 'SIZEOF_' not in main
registers = re.search(
    r'availableRegs\s*=\s*\(\s*vanillaRegs\s+(\d+)\s*,\s*floatRegs\s+(\d+)'
    r'\s*,\s*doubleRegs\s+(\d+)\s*,\s*longRegs\s+(\d+)\s*\)', main,
)
assert registers is not None
assert list(map(int, registers.groups())) == [
    configuration['registerMaxima'][kind] for kind in ('VANILLA', 'FLOAT', 'DOUBLE', 'LONG')
]
assert re.search(r'argSize D\s*=\s*\(8\s*`quot`\s*8\s*::\s*Int\)', main)
assert re.search(r'argSize L\s*=\s*\(8\s*`quot`\s*8\s*::\s*Int\)', main)
assert all(name in main for name in ('genApply', 'genStackApply', 'genStackSave', 'genBitmapArray'))
print('genapply-configuration-ok')
