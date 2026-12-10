"""Inventory and stage the authored GHC 6.2.2 MicroHs hosted sources.

Only source I/O happens here. Run ``--phase inventory`` before recipe patches,
then ``--phase stage`` after them and before any declared source generator.
Static upstream boot interfaces and compatibility facades are staged by the recipe.
The ordinary CI build owns all configure, C, Happy, Alex, cpphs and MHS work.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil


COMPILER_DIRS = (
    'utils basicTypes types hsSyn prelude rename typecheck deSugar coreSyn '
    'specialise simplCore stranal stgSyn simplStg codeGen absCSyn main '
    'profiling parser cprAnalysis compMan ndpFlatten'
).split()
EXCLUDED = {
    'ghc/compiler/hsSyn/HsGeneric.hs',
    'ghc/compiler/deSugar/DsMeta.hs',
    'ghc/compiler/typecheck/TcSplice.lhs',
    'ghc/compiler/hsSyn/Convert.lhs',
}
GRAMMARS = {
    'ghc/compiler/main/ParsePkgConf.y': 'ghc/compiler/main/ParsePkgConf.hs',
    'ghc/compiler/parser/Parser.y': 'ghc/compiler/parser/Parser.hs',
    'ghc/compiler/parser/ParserCore.y': 'ghc/compiler/parser/ParserCore.hs',
    'ghc/compiler/parser/Lexer.x': 'ghc/compiler/parser/Lexer.hs',
}
PRIMOPS = {
    'primop-data-decl.hs-incl': '--data-decl',
    'primop-tag.hs-incl': '--primop-tag',
    'primop-list.hs-incl': '--primop-list',
    'primop-has-side-effects.hs-incl': '--has-side-effects',
    'primop-out-of-line.hs-incl': '--out-of-line',
    'primop-commutable.hs-incl': '--commutable',
    'primop-needs-wrapper.hs-incl': '--needs-wrapper',
    'primop-can-fail.hs-incl': '--can-fail',
    'primop-strictness.hs-incl': '--strictness',
    'primop-primop-info.hs-incl': '--primop-primop-info',
}
REGENERATED = set(GRAMMARS.values()) | {
    'ghc/compiler/main/Config.hs',
    'ghc/compiler/prelude/primops.txt',
    'ghc/includes/config.h',
    'ghc/includes/DerivedConstants.h',
    'ghc/includes/NativeDefs.h',
    'ghc/rts/AutoApply.hc',
    'mk/config.h',
    'mk/config.mk',
} | {'ghc/compiler/' + name for name in PRIMOPS}
SOURCE_TREES = (
    'ghc/compiler', 'ghc/includes', 'ghc/driver', 'ghc/mk',
    'ghc/utils/unlit', 'ghc/utils/genprimopcode', 'ghc/utils/genapply',
    'ghc/utils/hsc2hs', 'ghc/utils/ghc-pkg', 'mk',
)
SOURCE_FILES = (
    'ghc/LICENSE', 'ghc/VERSION', 'libraries/base/LICENSE',
    'libraries/base/cbits/rawSystem.c', 'configure', 'configure.ac',
    'aclocal.m4', 'config.guess', 'config.sub', 'install-sh',
    'Makefile', 'Makefile.config', 'README', 'ghc/rts/gmp/COPYING.LIB',
)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def write_json(path, value):
    path.write_text(json.dumps(value, indent=2) + '\n')


def require(condition, message):
    if not condition:
        raise ValueError(message)


def inventory(root):
    destination = root / 'reconstruction'
    require(not destination.exists(), 'inventory requires an unprepared source tree')
    paths = set(SOURCE_FILES)
    for directory in SOURCE_TREES:
        require((root / directory).is_dir(), 'missing source directory: ' + directory)
        paths.update(str(p.relative_to(root)) for p in (root / directory).rglob('*') if p.is_file())
    records = {}
    for name in sorted(paths):
        data = (root / name).read_bytes()
        target = destination / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        records[name] = {
            'sha256': digest(data),
            'bytes': len(data),
            'role': 'shipped-generated-output' if name in REGENERATED else 'authored-source-or-build-input',
        }
    require(all(name in records for name in GRAMMARS), 'incomplete authored grammar inventory')
    write_json(root / 'source-inventory.json', {
        'sourceBundle': 'ghc-6.2.2',
        'compilerVersion': '6.2.2',
        'sourceIdentity': 'verified-official-release-archive',
        'profile': 'microhs-hosted-via-c-x86_64-linux',
        'originalFiles': records,
        'licenses': ['ghc/LICENSE', 'libraries/base/LICENSE', 'ghc/rts/gmp/COPYING.LIB'],
        'authoredGrammars': GRAMMARS,
        'authoredPrimops': 'ghc/compiler/prelude/primops.txt.pp',
        'sourceFeatures': {
            'batchCompiler': True,
            'interfaceReaderWriter': True,
            'packageConfigurationParser': True,
            'externalCoreParser': True,
            'haskellParserLexer': True,
            'viaCBackend': True,
            'nativeCodeGenerator': False,
            'interpreterAndTemplateHaskell': False,
            'reason': 'upstream has no x86_64 NCG; hosted stage has no GHC RTS bytecode linker',
        },
    })


def stage(root):
    inventory_path = root / 'source-inventory.json'
    receipt = json.loads(inventory_path.read_text())
    require(receipt['sourceBundle'] == 'ghc-6.2.2', 'wrong source inventory')
    # The same exact grammar and token definitions must reach Happy/Alex. Source
    # patches can port their Haskell actions, but no grammar is reconstructed.
    for grammar in GRAMMARS:
        require((root / grammar).is_file(), 'missing authored grammar: ' + grammar)
    removed = {}
    for name in sorted(REGENERATED):
        path = root / name
        if path.exists():
            removed[name] = digest(path.read_bytes())
            path.unlink()
    native = root / 'compiler-native'
    native.mkdir()
    # Preserve the actual shell-less execvp/waitpid implementation, including
    # argument-vector boundaries and EINTR handling, for the compiler FFI table.
    shutil.copyfile(root / 'libraries/base/cbits/rawSystem.c', native / 'rawSystem.c')
    compiler = root / 'ghc/compiler'
    modules = []
    for directory in COMPILER_DIRS:
        for path in sorted((compiler / directory).iterdir()):
            relative = str(path.relative_to(root))
            if path.suffix in ('.hs', '.lhs') and relative not in EXCLUDED:
                modules.append(relative)
    modules += sorted(GRAMMARS.values()) + ['ghc/compiler/main/Config.hs']
    require(len({Path(p).stem for p in modules}) == len(modules), 'duplicate selected compiler module')
    write_json(root / 'compiler-source-manifest.json', {
        'moduleSources': sorted(modules),
        'compilerDirectories': COMPILER_DIRS,
        'excludedModuleSources': sorted(EXCLUDED),
        'cppDefinitions': ['__MHS__=1', 'OMIT_NATIVE_CODEGEN=1'],
        'cppIncludeDirectories': ['ghc/compiler', 'ghc/compiler/codeGen', 'ghc/compiler/parser', 'ghc/includes'],
        'grammarGenerators': {name: {'tool': 'alex' if name.endswith('.x') else 'happy', 'output': output}
                              for name, output in GRAMMARS.items()},
        'primopGenerators': PRIMOPS,
        'nativeSource': 'compiler-native/rawSystem.c',
        'nativeSourceOrigin': 'libraries/base/cbits/rawSystem.c',
    })
    receipt['removedShippedGeneratedOutputs'] = removed
    receipt['selectedModuleCount'] = len(modules)
    receipt['selectedModuleSources'] = sorted(modules)
    receipt['hostHeaderPort'] = 'explicit __MHS__ library aliases, IORef globals and boxed string literals'
    receipt['nativeSources'] = {
        'compiler-native/rawSystem.c': {
            'original': 'libraries/base/cbits/rawSystem.c',
            'sha256': digest((native / 'rawSystem.c').read_bytes()),
            'license': 'libraries/base/LICENSE',
            'shellCommandConstruction': False,
        },
    }
    receipt['preparedSourceHashes'] = {
        str(path.relative_to(root)): digest(path.read_bytes())
        for directory in ('ghc/compiler', 'ghc/includes', 'compiler-native', 'compiler-compatibility')
        for path in sorted((root / directory).rglob('*')) if path.is_file()
    }
    reference = receipt['bootstrapReference']
    origins = {Path(name).name: name for name in
               reference['staticBootInterfaces'] + reference['libraryFacades']}
    receipt['staticCompatibilityFiles'] = {
        path.name: {'origin': origins[path.name], 'sha256': digest(path.read_bytes())}
        for path in sorted((root / 'compiler-compatibility').iterdir()) if path.is_file()
    }
    require(set(receipt['staticCompatibilityFiles']) == set(origins),
            'staged compatibility sources differ from the pinned input set')
    write_json(inventory_path, receipt)

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('root', type=Path)
parser.add_argument('version', choices=['6.2.2'])
parser.add_argument('--phase', choices=['inventory', 'stage'], required=True)
args = parser.parse_args()
root = args.root.resolve()
require((root / 'ghc/VERSION').read_text().strip() ==
        'The Glasgow Haskell Compiler, version ' + args.version, 'unexpected GHC source identity')
(inventory if args.phase == 'inventory' else stage)(root)
