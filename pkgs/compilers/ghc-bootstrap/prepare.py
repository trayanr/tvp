"""Inventory and stage the authored GHC 6.2.2 MicroHs hosted sources.

Only source I/O happens here. Run ``--phase inventory`` before recipe patches,
then ``--phase stage`` after them and before any declared source generator.
Finally run ``--phase imports`` on the actual generated/preprocessed Haskell modules.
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


def patch_versions(root):
    path = root / 'ghc/compiler/HsVersions.h'
    source = path.read_text()

    def once(before, after):
        nonlocal source
        require(source.count(before) == 1, 'unexpected HsVersions anchor: ' + before)
        source = source.replace(before, after)

    # The host compiler is identified explicitly. Do not select GHC primitive
    # branches or pretend that MicroHs is a particular historical GHC release.
    once('#if __GLASGOW_HASKELL__ >= 504\n', '''#ifdef __MHS__
#define CONCURRENT  Control.Concurrent
#define EXCEPTION   Control.Exception
#define DYNAMIC     Data.Dynamic
#define DATA_BITS   Data.Bits
#define DATA_INT    Data.Int
#define DATA_WORD   Data.Word
#define UNSAFE_IO   System.IO.Unsafe
#define TRACE       Debug.Trace
#define DATA_IOREF  Data.IORef
#define FIX_IO      System.IO
#define MONAD_ST    Control.Monad.ST
#define ST_ARRAY    Data.Array.ST
/* GLAEXTS has no portable equivalent. Its individual uses are ported at source. */
#elif __GLASGOW_HASKELL__ >= 504
''')
    once('#ifdef __GLASGOW_HASKELL__\n#define GLOBAL_VAR',
         '#if defined(__GLASGOW_HASKELL__) || defined(__MHS__)\n#define GLOBAL_VAR')
    once('#define SLIT(x)\t (FastString.mkLitString# (x#))\n#define FSLIT(x) (FastString.mkFastString# (x#))', '''#ifdef __MHS__
#define SLIT(x)  (FastString.mkLitString (x))
#define FSLIT(x) (FastString.mkFastString (x))
#else
#define SLIT(x)\t (FastString.mkLitString# (x#))
#define FSLIT(x) (FastString.mkFastString# (x#))
#endif''')
    path.write_text(source)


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
    patch_versions(root)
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
        for directory in ('ghc/compiler', 'ghc/includes', 'compiler-native')
        for path in sorted((root / directory).rglob('*')) if path.is_file()
    }
    write_json(inventory_path, receipt)

def prepare_boot_interfaces(root, prepared):
    """Translate authored GHC interfaces, preserving real aliases and classes.

    GHC's textual .hi-boot-6 files have implicit qualified-name resolution.
    MicroHs reads Haskell .hs-boot files, which require explicit imports. The
    small extra type interfaces below break the resulting import cycles. Their
    abstract data heads and exact synonym expansions are checked against the
    authored implementation; they never replace the real implementation module.
    """
    manifest = json.loads((root / 'compiler-source-manifest.json').read_text())
    modules = {Path(name).stem: root / name for name in manifest['moduleSources']}
    # (authored declaration, emitted declaration). Qualification only identifies
    # the exact source type; aliases remain aliases, and data remains opaque.
    additions = {
        'AbsCSyn': [('data RegRelative', 'data RegRelative'),
                    ('type VirtualSpOffset = Int', 'type VirtualSpOffset = Int')],
        'BasicTypes': [('data EP a', 'data EP a')],
        'CgMonad': [('newtype FCode a', 'data FCode a'), ('type Code = FCode ()', 'type Code = FCode ()')],
        'DsMonad': [('newtype DsM result', 'data DsM result'), ('data DsMatchContext', 'data DsMatchContext')],
        'DsUtils': [('data EquationInfo', 'data EquationInfo'), ('data MatchResult', 'data MatchResult')],
        'HsBinds': [('data HsBinds id', 'data HsBinds id')],
        'HsDecls': [('data HsGroup id', 'data HsGroup id'), ('data HsDecl id', 'data HsDecl id')],
        'HsExpr': [('data HsMatchContext id', 'data HsMatchContext id'), ('data HsBracket id', 'data HsBracket id')],
        'HsPat': [('data Pat id', 'data Pat id'), ('type OutPat id = Pat id', 'type OutPat id = Pat id')],
        'HscTypes': [('data ModIface', 'data ModIface')],
        'Module': [('newtype ModuleName', 'data ModuleName')],
        'NameSet': [('type NameSet = UniqSet Name', 'type NameSet = UniqSet.UniqSet Name.Name'),
                    ('type FreeVars = NameSet', 'type FreeVars = NameSet'),
                    ('type Defs = NameSet', 'type Defs = NameSet'),
                    ('type Uses = NameSet', 'type Uses = NameSet'),
                    ('type DefUse = (Maybe Defs, Uses)', 'type DefUse = (Maybe Defs, Uses)'),
                    ('type DefUses = [DefUse]', 'type DefUses = [DefUse]')],
        'RdrHsSyn': [('type RdrNameHsBinds = HsBinds RdrName', 'type RdrNameHsBinds = HsBinds.HsBinds RdrName.RdrName'),
                     ('type RdrNameHsDecl = HsDecl RdrName', 'type RdrNameHsDecl = HsDecls.HsDecl RdrName.RdrName')],
        'RdrName': [('data RdrName', 'data RdrName')],
        'RnHsSyn': [('type RenamedGRHSs = GRHSs Name', 'type RenamedGRHSs = HsExpr.GRHSs Name.Name'),
                    ('type RenamedHsBinds = HsBinds Name', 'type RenamedHsBinds = HsBinds.HsBinds Name.Name'),
                    ('type RenamedHsExpr = HsExpr Name', 'type RenamedHsExpr = HsExpr.HsExpr Name.Name'),
                    ('type RenamedMatch = Match Name', 'type RenamedMatch = HsExpr.Match Name.Name')],
        'StgSyn': [('data GenStgExpr bndr occ', 'data GenStgExpr bndr occ'),
                   ('type StgExpr = GenStgExpr Id Id', 'type StgExpr = GenStgExpr Var.Id Var.Id')],
        'TcHsSyn': [('type TcExpr = HsExpr TcId', 'type TcExpr = HsExpr.HsExpr TcRnTypes.TcId'),
                    ('type TcGRHSs = GRHSs TcId', 'type TcGRHSs = HsExpr.GRHSs TcRnTypes.TcId'),
                    ('type TcMatch = Match TcId', 'type TcMatch = HsExpr.Match TcRnTypes.TcId'),
                    ('type TypecheckedHsBinds = HsBinds Id', 'type TypecheckedHsBinds = HsBinds.HsBinds Var.Id'),
                    ('type TypecheckedHsExpr = HsExpr Id', 'type TypecheckedHsExpr = HsExpr.HsExpr Var.Id'),
                    ('type TypecheckedPat = OutPat Id', 'type TypecheckedPat = HsPat.OutPat Var.Id')],
        'TcRnTypes': [('newtype TcRn m a', 'data TcRn m a'), ('data TcLclEnv', 'data TcLclEnv'),
                      ('data RnLclEnv', 'data RnLclEnv'), ('data TcGblEnv', 'data TcGblEnv'),
                      ('data WhereFrom', 'data WhereFrom'),
                      ('type TcId = Id', 'type TcId = Var.Id'),
                      ('type TcM a = TcRn TcLclEnv a', 'type TcM a = TcRn TcLclEnv a'),
                      ('type RnM a = TcRn RnLclEnv a', 'type RnM a = TcRn RnLclEnv a')],
        'TcType': [('type TcType = Type', 'type TcType = TypeRep.Type'),
                   ('type TcTauType = TcType', 'type TcTauType = TcType')],
        'TcUnify': [('data Expected ty', 'data Expected ty')],
        'UniqFM': [('data UniqFM ele', 'data UniqFM ele')],
        'UniqSet': [('type UniqSet a = UniqFM a', 'type UniqSet a = UniqFM.UniqFM a')],
        'Var': [('data Var', 'data Var'), ('type Id = Var', 'type Id = Var'), ('type TyVar = Var', 'type TyVar = Var')],
        'VarEnv': [('type VarEnv elt = UniqFM elt', 'type VarEnv elt = UniqFM.UniqFM elt'),
                   ('type IdEnv elt = VarEnv elt', 'type IdEnv elt = VarEnv elt')],
    }
    originals = {path.name.removesuffix('.hi-boot-6'): path
                 for path in (root / 'ghc/compiler').rglob('*.hi-boot-6')
                 if path.name.removesuffix('.hi-boot-6') in modules}
    texts, records = {}, {}

    def interface(module):
        if module in texts:
            return
        require(module in originals or module in additions, 'missing authored boot interface: ' + module)
        origin = originals.get(module)
        text = origin.read_text() if origin else 'module ' + module + ' where\n'
        require(text.startswith('module ' + module + ' where'), 'unexpected original boot header: ' + module)
        # These are genuine reexports of the indicated source types.
        text = text.replace('GHC.Base.Bool', 'Bool')
        text = text.replace('Type.PredType', 'TypeRep.PredType')
        text = re.sub(r'\b' + re.escape(module) + r'\.', '', text)
        authored = modules[module].read_bytes().decode('latin1')
        checked = []
        for original, emitted in additions.get(module, []):
            kind, name = original.split()[:2]
            match = re.search(r'^' + kind + r'\s+' + re.escape(name) + r'\b[^\n]*', authored, re.M)
            require(match is not None, 'missing actual boot declaration: ' + module + '.' + name)
            actual = match.group().split('--', 1)[0].strip()
            if kind in ('data', 'newtype'):
                actual = actual.split('=', 1)[0].strip()
            require(' '.join(actual.split()) == original,
                    'changed authored boot declaration: ' + module + '.' + name + ': ' + actual)
            # Original .hi-boot-6 may already include a declaration.
            if not re.search(r'^(?:data|newtype|type)\s+' + re.escape(name) + r'\b', text, re.M):
                text += '\n' + emitted + '\n'
            checked.append({'authored': original, 'interface': emitted})
        texts[module] = text
        records[module] = {'originalInterface': str(origin.relative_to(root)) if origin else None,
                           'implementationSource': str(modules[module].relative_to(root)),
                           'sourceCheckedDeclarations': checked}
        dependencies = {}
        for dependency, identifier in re.findall(r'\b([A-Z][A-Za-z0-9_]*(?:\.[A-Z][A-Za-z0-9_]*)*)\.([A-Z][A-Za-z0-9_]*)', text):
            if dependency == module:
                continue
            dependencies.setdefault(dependency, set()).add(identifier)
        imports = []
        for dependency, identifiers in sorted(dependencies.items()):
            if dependency in modules and dependency != 'Outputable':
                interface(dependency)
                for identifier in identifiers:
                    require(re.search(r'^(?:data|newtype|type)\s+' + re.escape(identifier) + r'\b', texts[dependency], re.M)
                            is not None, 'missing exact boot dependency: ' + dependency + '.' + identifier)
                imports.append('import {-# SOURCE #-} qualified ' + dependency)
            else:
                # OutputableBndr remains the actual class and its actual method
                # dictionary. SDK types likewise retain their installed identity.
                imports.append('import qualified ' + dependency)
        first, rest = text.split('\n', 1)
        texts[module] = first + '\n' + '\n'.join(imports) + '\n' + rest
        records[module]['dependencyImports'] = imports

    needed = set()
    for path in prepared.glob('*.hs'):
        # Source imports are declarations, not examples inside line comments.
        needed.update(re.findall(r'^[ \t]*import\s+\{-#\s*SOURCE\s*#-\}\s+(?:qualified\s+)?([A-Z]\w*)',
                                 path.read_text(), re.M))
    for module in sorted(needed):
        interface(module)
    for module, text in sorted(texts.items()):
        target = prepared / (module + '.hs-boot')
        target.write_text(text)
        records[module]['sha256'] = digest(target.read_bytes())
    return records


def route_imports(root, prepared_directory):
    """Route actual preprocessed import declarations to their real SDK modules.

    This phase runs after declared generators and cpphs. Thus authored grammar,
    token definitions and all original GHC branches remain in reconstruction.
    """
    prepared = root / prepared_directory
    require(prepared.is_dir(), 'missing actual preprocessed compiler directory')
    direct = {
        'Char': 'Data.Char', 'List': 'Data.List', 'Maybe': 'Data.Maybe',
        'Monad': 'Control.Monad', 'Ratio': 'Data.Ratio', 'Array': 'Data.Array',
        'Ix': 'Data.Ix', 'Complex': 'Data.Complex',
        'Directory': 'System.Directory', 'Time': 'System.Time',
    }
    io_errors = set('''IOError ioError userError isAlreadyExistsError isDoesNotExistError
        isAlreadyInUseError isFullError isEOFError isIllegalOperation isPermissionError
        isUserError ioeGetErrorType ioeGetLocation ioeGetErrorString ioeGetHandle
        ioeGetFileName ioeSetErrorType ioeSetErrorString ioeSetLocation ioeSetHandle
        ioeSetFileName catch try catchIOError tryIOError'''.split())
    # Haskell98 IO.bracket has the same type as this source-owned modern
    # implementation. Its bracket_ has a different type and is not used by GHC.
    io_cleanup = {'bracket'}
    # A full modern error-module import also exposes IOErrorType constructors,
    # including Interrupted, which collides with Panic.GhcException.Interrupted.
    # Legacy IO exported the error operations, not those constructors.
    io_error_exports = sorted(io_errors - {'catch', 'try'})
    system = {
        'ExitCode': 'System.Exit', 'exitWith': 'System.Exit',
        'exitFailure': 'System.Exit', 'exitSuccess': 'System.Exit',
        'getArgs': 'System.Environment', 'getProgName': 'System.Environment',
        'getEnv': 'System.Environment', 'lookupEnv': 'System.Environment',
        'getEnvironment': 'System.Environment', 'withArgs': 'System.Environment',
        'withProgName': 'System.Environment', 'system': 'System.Process',
    }

    def entries(text):
        output, start, depth = [], 0, 0
        for i, character in enumerate(text):
            if character == '(':
                depth += 1
            elif character == ')':
                depth -= 1
            elif character == ',' and depth == 0:
                output.append(text[start:i].strip())
                start = i + 1
        output.append(text[start:].strip())
        require(all(output), 'empty legacy import item')
        return output

    def rename_io_identifiers(text):
        # Skip strings, character literals and nested Haskell comments. Qualified
        # E.catch/Exception.try are the separate dynamic exception API.
        result, offset, unqualified_names = [], 0, set()
        token = re.compile(r'(?<![\w\'.])(?:IO\.)?(catch|try)(?![\w\'])')
        while offset < len(text):
            if text.startswith('--', offset):
                end = text.find('\n', offset)
                end = len(text) if end < 0 else end
            elif text.startswith('{-', offset):
                end, depth = offset + 2, 1
                while depth and end < len(text):
                    if text.startswith('{-', end):
                        depth += 1
                        end += 2
                    elif text.startswith('-}', end):
                        depth -= 1
                        end += 2
                    else:
                        end += 1
            elif text[offset] == '"' or (text[offset] == "'" and
                    re.match(r"'(?:\\.|[^'\\\n])'", text[offset:])):
                quote, end = text[offset], offset + 1
                while end < len(text):
                    if text[end] == '\\':
                        end += 2
                    elif text[end] == quote:
                        end += 1
                        break
                    else:
                        end += 1
            else:
                match = token.match(text, offset)
                if match:
                    old = match.group(0)
                    replacement = {'catch': 'catchIOError', 'try': 'tryIOError'}[match.group(1)]
                    result.append(('IO.' if old.startswith('IO.') else '') + replacement)
                    if not old.startswith('IO.'):
                        unqualified_names.add(replacement)
                    offset = match.end()
                    continue
                end = offset + 1
            result.append(text[offset:end])
            offset = end
        return ''.join(result), unqualified_names

    changes = {}
    for path in sorted(prepared.rglob('*.hs')):
        source = path.read_text()
        lines = source.splitlines(keepends=True)
        output, journal, old_io = [], [], False
        provided_io_errors = set()
        index = 0
        while index < len(lines):
            line = lines[index]
            match = re.match(r'^(import\s+(?:qualified\s+)?)([A-Za-z][A-Za-z0-9_.]*)(.*)', line)
            if match is None or match.group(2) not in set(direct) | {'IO', 'System'}:
                output.append(line)
                index += 1
                continue
            prefix, old, tail = match.groups()
            declaration = line
            while declaration.count('(') > declaration.count(')'):
                index += 1
                require(index < len(lines), 'unterminated legacy import: ' + str(path))
                declaration += lines[index]
            remainder = declaration[len(prefix) + len(old):].strip()
            # Preserve qualification aliases; old unaliased module qualification
            # (e.g. List.elem and IO.catch) remains valid through an explicit alias.
            alias = old
            alias_match = re.match(r'as\s+(\w+)\s*(.*)', remainder, re.S)
            if alias_match:
                alias, remainder = alias_match.groups()
            qualifier = 'qualified ' if 'qualified' in prefix else ''
            if old in direct:
                replacement = 'import ' + qualifier + direct[old] + ' as ' + alias
                replacement += (' ' + remainder if remainder else '') + '\n'
            else:
                require(not remainder or (remainder.startswith('(') and remainder.endswith(')')),
                        'unsupported legacy import selection: ' + declaration)
                selected = entries(remainder[1:-1]) if remainder else None
                groups = {}
                if old == 'IO':
                    old_io = True
                    if selected is None:
                        groups = {'System.IO': None, 'System.IO.Error': io_error_exports,
                                  'Control.Exception': sorted(io_cleanup)}
                    else:
                        for entry in selected:
                            name = re.match(r'\w+', entry)
                            require(name is not None, 'unexpected IO import item: ' + entry)
                            module = ('Control.Exception' if name.group(0) in io_cleanup else
                                      'System.IO.Error' if name.group(0) in io_errors else 'System.IO')
                            entry = {'catch': 'catchIOError', 'try': 'tryIOError'}.get(entry, entry)
                            groups.setdefault(module, []).append(entry)
                    if not qualifier and 'System.IO.Error' in groups:
                        items = groups['System.IO.Error']
                        provided_io_errors.update(
                            ('catchIOError', 'tryIOError') if items is None else
                            (re.match(r'\w+', item).group(0) for item in items))
                elif selected is None:
                    groups = {'System.Environment': None, 'System.Exit': None,
                              'System.Process': ['system']}
                else:
                    for entry in selected:
                        name = re.match(r'\w+', entry)
                        require(name is not None and name.group(0) in system,
                                'unexpected System import item: ' + entry)
                        groups.setdefault(system[name.group(0)], []).append(entry)
                replacement = ''.join('import ' + qualifier + module + ' as ' + alias
                                      + (' (' + ', '.join(items) + ')' if items is not None else '')
                                      + '\n' for module, items in groups.items())
            journal.append({'original': declaration.strip(), 'actual': replacement.strip()})
            output.append(replacement)
            index += 1
        result = ''.join(output)
        implicit_io_errors = []
        if old_io:
            result, unqualified_names = rename_io_identifiers(result)
            # Haskell98 Prelude.catch need not appear in an explicit IO import
            # selection. Its modern typed name must still be brought into scope.
            implicit_io_errors = sorted(unqualified_names - provided_io_errors)
            if implicit_io_errors:
                first_import = re.search(r'^import\s', result, re.M)
                require(first_import is not None, 'missing routed IO import: ' + str(path))
                position = first_import.start()
                declaration = 'import System.IO.Error (' + ', '.join(implicit_io_errors) + ')\n'
                result = result[:position] + declaration + result[position:]
        added_prelude = not re.search(r'^import\s+(?:qualified\s+)?Prelude\b', result, re.M)
        if added_prelude:
            first_import = re.search(r'^import\s', result, re.M)
            if first_import:
                position = first_import.start()
            else:
                header = re.search(r'^module\b[\s\S]*?\bwhere\b', result, re.M)
                require(header is not None, 'missing actual Haskell module header: ' + str(path))
                position = header.end()
                result = result[:position] + '\n' + result[position:]
                position += 1
            result = result[:position] + 'import Prelude hiding ((<>))\n' + result[position:]
        if result != source:
            path.write_text(result)
            changes[str(path.relative_to(root))] = {
                'imports': journal, 'typedIOErrorNames': old_io, 'explicitPreludeHidesModernAppend': added_prelude,
                'implicitHaskell98IOErrorImports': implicit_io_errors,
                'sha256': digest(result.encode()),
            }
    inventory_path = root / 'source-inventory.json'
    receipt = json.loads(inventory_path.read_text())
    receipt['actualPreparedImportRouting'] = changes
    receipt['bootInterfaces'] = prepare_boot_interfaces(root, prepared)
    receipt['generatedCompilerModules'] = {
        path.name: digest(path.read_bytes()) for path in sorted(prepared.glob('*.hs'))
    }
    write_json(inventory_path, receipt)



parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('root', type=Path)
parser.add_argument('version', choices=['6.2.2'])
parser.add_argument('--phase', choices=['inventory', 'stage', 'imports'], required=True)
parser.add_argument('--prepared-directory', default='compiler-prepared')
args = parser.parse_args()
root = args.root.resolve()
require((root / 'ghc/VERSION').read_text().strip() ==
        'The Glasgow Haskell Compiler, version ' + args.version, 'unexpected GHC source identity')
if args.phase == 'imports':
    route_imports(root, args.prepared_directory)
else:
    (inventory if args.phase == 'inventory' else stage)(root)
