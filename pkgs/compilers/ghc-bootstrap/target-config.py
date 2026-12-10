"""Run the original GHC C configuration and target probes in ordinary CI.

This is an executable build step, never a source-review check. All executable
paths are declared arguments; no GHC or prebuilt GHC output is a prerequisite.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess


HTYPES = '''char|signed char|unsigned char|short|unsigned short|int|unsigned int|long|unsigned long|long long|unsigned long long|float|double|ptrdiff_t|size_t|wchar_t|sig_atomic_t|clock_t|time_t|dev_t|ino_t|mode_t|off_t|pid_t|gid_t|uid_t|cc_t|speed_t|tcflag_t|blkcnt_t|nlink_t|ssize_t|rlim_t|wint_t'''.split('|')
CFLAGS = ['-std=gnu89', '-Wno-error=implicit-function-declaration',
          '-Wno-error=implicit-int', '-Wno-error=int-conversion',
          '-Wno-error=incompatible-pointer-types']


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def haskell_string(value):
    # Haskell numeric escapes use a terminating \&; JSON's \uNNNN is not Haskell.
    output = '"'
    for character in value:
        if character in ('"', '\\'):
            output += '\\' + character
        elif ord(character) < 32 or ord(character) == 127:
            output += '\\' + str(ord(character)) + '\\&'
        else:
            output += character
    return output + '"'


def definitions(text):
    return dict(re.findall(r'^#define\s+(\w+)\s+([^\n]+)$', text, re.M))


def execute(argv, *, cwd, environment=None, output=None):
    # argv remains an argument vector, including all paths with shell metacharacters.
    if output is None:
        subprocess.run(argv, cwd=cwd, env=environment, check=True)
    else:
        with output.open('wb') as stream:
            subprocess.run(argv, cwd=cwd, env=environment, stdout=stream, check=True)


def target_probe(root, cc):
    source = root / 'target-configuration/target-facts.c'
    source.parent.mkdir()
    body = '''/* Actual native target observations, independently checked against configure. */
#include <stdio.h>
#include <stddef.h>
#include <stdint.h>
#include <wchar.h>
#include <signal.h>
#include <time.h>
#include <termios.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <sys/resource.h>
#if !defined(__x86_64__) || !defined(__linux__) || !defined(__LP64__)
#error "Only native x86_64 Linux LP64 is qualified for this hosted compiler"
#endif
#define HTYPE(name, type) do { \\
  if ((type)((int)((type)1.4)) == (type)1.4) \\
    printf("#define HTYPE_%s %s%zu\\n", name, ((type)-1 < (type)0) ? "Int" : "Word", sizeof(type) * 8); \\
  else printf("#define HTYPE_%s %s\\n", name, sizeof(type) > sizeof(double) ? "LDouble" : sizeof(type) == sizeof(double) ? "Double" : "Float"); \\
} while (0)
int main(void) {
  puts("#define TVP_PROBE_X86_64_LINUX_LP64 1");
'''
    for ctype in HTYPES:
        body += '  HTYPE("' + ctype.upper().replace(' ', '_') + '", ' + ctype + ');\n'
    for name, ctype in [
        ('CHAR', 'char'), ('SHORT', 'short'), ('INT', 'int'), ('LONG', 'long'),
        ('LONG_LONG', 'long long'), ('UNSIGNED_INT', 'unsigned int'),
        ('FLOAT', 'float'), ('DOUBLE', 'double'), ('VOID_P', 'void *'),
    ]:
        body += '  printf("#define SIZEOF_' + name + ' %zu\\n", sizeof(' + ctype + '));\n'
    body += '  return 0;\n}\n'
    source.write_text(body)
    executable = root / 'target-configuration/target-facts'
    execute([cc, '-std=gnu11', '-O2', str(source), '-o', str(executable)], cwd=root)
    output = root / 'target-configuration/target-facts.h'
    execute([str(executable)], cwd=root, output=output)
    observed = definitions(output.read_text())
    require(observed['TVP_PROBE_X86_64_LINUX_LP64'] == '1', 'unqualified selected native C target')
    require(observed['SIZEOF_VOID_P'] == observed['SIZEOF_LONG'] == '8', 'non-LP64 target')
    configured = definitions((root / 'mk/config.h').read_text())
    for name, value in observed.items():
        if name.startswith(('HTYPE_', 'SIZEOF_')):
            require(configured.get(name) == value,
                    'configure and independent native C probe disagree: ' + name + ': '
                    + repr(configured.get(name)) + ' != ' + repr(value))
    return observed


def make_values(root, make, names, overrides):
    directory = root / 'target-configuration/make-values'
    directory.mkdir()
    # GNU make expands the same original values used by compiler/Makefile.
    # $(file) writes values directly, without echo, shell interpolation or an
    # incorrect home-grown parser for conditional/recursive make definitions.
    text = 'include mk/config.mk\ninclude ghc/mk/version.mk\ninclude ghc/mk/paths.mk\n'
    text += '\n.PHONY: tvp-config-values\ntvp-config-values:\n'
    for name in sorted(names):
        require(re.fullmatch(r'[A-Za-z_][A-Za-z_0-9]*', name), 'invalid original make variable')
        text += '\t$(file >target-configuration/make-values/' + name + ',$(' + name + '))\n'
    path = root / 'target-configuration/values.mk'
    path.write_text(text)
    execute([make, '--no-print-directory', '-rR', '-f', str(path),
             *[key + '=' + value for key, value in overrides.items()], 'tvp-config-values'], cwd=root)
    return {name: (directory / name).read_text().removesuffix('\n') for name in names}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    for option in ('cc', 'make', 'shell', 'host-compiler', 'prefix', 'perl', 'cpp', 'cp', 'diff', 'happy', 'alex'):
        parser.add_argument('--' + option, required=True)
    parser.add_argument('--host-version', required=True)
    parser.add_argument('--profile', choices=('registered', 'unregistered'), default='unregistered')
    args = parser.parse_args()
    root = args.root.resolve()
    for name in ('cc', 'make', 'shell', 'host_compiler', 'prefix', 'perl', 'cpp', 'cp', 'diff', 'happy', 'alex'):
        value = getattr(args, name)
        require(Path(value).is_absolute(), name + ' must be a declared absolute path')
        require(not any(character in value for character in '\n\r\0'), 'invalid tool path: ' + name)
    require(re.fullmatch(r'\d+(?:\.\d+)+', args.host_version), 'invalid MicroHs release version')
    require((root / 'ghc/VERSION').read_text().strip() ==
            'The Glasgow Haskell Compiler, version 6.2.2', 'unexpected source release')
    require('--enable-tvp-microhs-host' in (root / 'configure').read_text(), 'missing explicit hosted configuration patch')
    host_version = subprocess.check_output([args.host_compiler, '--numeric-version'], text=True).strip()
    require(host_version == args.host_version, 'declared MicroHs host version differs from actual executable')
    environment = dict(os.environ)
    # Prevent an ambient compiler or stale configure cache from changing the host.
    for key in list(environment):
        if key.startswith(('ac_cv_', 'fptools_cv_', 'fp_cv_')):
            del environment[key]
    environment.update({
        'CC': args.cc, 'CFLAGS': ' '.join(CFLAGS), 'CPP': args.cpp,
        'CONFIG_SHELL': args.shell, 'CONFIG_SITE': '/dev/null', 'GHC': '', 'PerlCmd': args.perl,
        'HappyCmd': args.happy, 'AlexCmd': args.alex,
    })
    configure = [args.shell, './configure', '--cache-file=/dev/null',
                 '--build=x86_64-unknown-linux', '--host=x86_64-unknown-linux',
                 '--target=x86_64-unknown-linux', '--prefix=' + args.prefix,
                 '--enable-tvp-microhs-host', '--with-ghc=', '--with-hc=' + args.host_compiler,
                 '--with-gcc=' + args.cc]
    execute(configure, cwd=root, environment=environment)
    observations = target_probe(root, args.cc)
    # Extract every unconditional Config.hs field from the actual compiler rule.
    recipe = (root / 'ghc/compiler/Makefile').read_text()
    section = recipe.split('$(CONFIG_HS) :', 1)[1].split('CLEAN_FILES += $(CONFIG_HS)', 1)[0]
    pairs = re.findall(r'@echo "(c\w+)\s*=\s*\\"\$\((\w+)\)\\""', section)
    require(len(pairs) == 36, 'unexpected upstream Config.hs field inventory: ' + str(len(pairs)))
    # ILX is not part of this original target profile.
    pairs = [(field, variable) for field, variable in pairs if field not in ('cILX2IL', 'cILASM')]
    platform_names = {
        prefix + suffix for prefix in ('Host', 'Target', 'Build')
        for suffix in ('Platform_CPP', 'Arch_CPP', 'OS_CPP', 'Vendor_CPP')
    }
    names = {variable for _, variable in pairs} | platform_names | {
        'BUILDPLATFORM', 'BootingFromHc', 'BootingFromUnregisterisedHc', 'GhcWithInterpreter',
    }
    values = make_values(root, args.make, names, {
        'FPTOOLS_TOP': str(root), 'GHC_TOP': str(root / 'ghc'),
        'GhcVersion': 'MicroHs ' + host_version,
        'GhcUnregisterised': 'YES' if args.profile == 'unregistered' else 'NO',
        'GhcWithInterpreter': 'NO',
        'CP': args.cp, 'PERL': args.perl, 'CONTEXT_DIFF': args.diff + ' -C 1',
        'EnableWin32DLLs': 'NO',
    })
    require(values['BootingFromHc'] == values['BootingFromUnregisterisedHc'] == 'NO',
            'hosted configuration must not claim an intermediate-C bootstrap')
    require(values['TARGETPLATFORM'] == 'x86_64-unknown-linux', 'unexpected target metadata')
    require(values['HOSTPLATFORM'] == values['BUILDPLATFORM'] == values['TARGETPLATFORM'],
            'hosted compiler requires native build/host/target equality')
    require(values['GhcWithNativeCodeGen'] == values['GhcWithInterpreter'] == 'NO',
            'unqualified x86_64 native backend or GHCi configuration')
    config = 'module Config where\n' + ''.join(
        field + ' :: String\n' + field + ' = ' + haskell_string(values[variable]) + '\n'
        for field, variable in pairs)
    (root / 'ghc/compiler/main/Config.hs').write_text(config)
    # Mirror includes/Makefile's configuration-header composition exactly.
    header = '#ifndef __FPTOOLS_CONFIG_H__\n#define __FPTOOLS_CONFIG_H__\n'
    for prefix, upper in (('Host', 'HOST'), ('Target', 'TARGET'), ('Build', 'BUILD')):
        header += '#define ' + prefix + 'Platform_TYPE ' + values[prefix + 'Platform_CPP'] + '\n'
        header += '#define ' + values[prefix + 'Platform_CPP'] + '_' + upper + ' 1\n'
        for part in ('Arch', 'OS', 'Vendor'):
            value = values[prefix + part + '_CPP']
            header += '#define ' + value + '_' + upper + '_' + part.upper() + ' 1\n'
            if part != 'Vendor':
                header += '#define ' + upper + '_' + part.upper() + ' ' + json.dumps(value) + '\n'
    header += (root / 'mk/config.h').read_text() + '\n#endif /* __FPTOOLS_CONFIG_H__ */\n'
    includes = root / 'ghc/includes'
    (includes / 'config.h').write_text(header)
    no_regs = ['-DNO_REGS', '-DUSE_MINIINTERPRETER'] if args.profile == 'unregistered' else []
    for source, output in [('mkDerivedConstants.c', 'DerivedConstants.h'), ('mkNativeHdr.c', 'NativeDefs.h')]:
        executable = root / 'target-configuration' / source.removesuffix('.c')
        execute([args.cc, *CFLAGS, '-O2', '-include', 'stdio.h', '-DIN_STG_CODE=0',
                 *no_regs, '-I' + str(includes), str(includes / source), '-o', str(executable)], cwd=root)
        execute([str(executable)], cwd=root, output=includes / output)
        require('#define ' in (includes / output).read_text(), 'empty native constants output: ' + output)
    inventory = json.loads((root / 'source-inventory.json').read_text())
    inventory['configuration'] = {
        'compiler': args.cc, 'hostCompiler': args.host_compiler, 'hostCompilerVersion': host_version,
        'cBooterVersion': 'MicroHs ' + host_version, 'prefix': args.prefix,
        'build': values['BUILDPLATFORM'], 'host': values['HOSTPLATFORM'], 'target': values['TARGETPLATFORM'],
        'registerProfile': args.profile, 'intermediateCBootstrap': False,
        'configureCommand': configure, 'configureCFlags': CFLAGS,
        'targetFacts': observations, 'configFields': {field: values[var] for field, var in pairs},
        'generatedHeaderHashes': {name: sha(includes / name) for name in ('config.h', 'DerivedConstants.h', 'NativeDefs.h')},
        'configModuleSha256': sha(root / 'ghc/compiler/main/Config.hs'),
        'configureLogSha256': sha(root / 'config.log'),
    }
    (root / 'source-inventory.json').write_text(json.dumps(inventory, indent=2) + '\n')


if __name__ == '__main__':
    main()
