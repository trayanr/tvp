"""Install the hosted compiler's relocatable entry points and original drivers."""
import argparse
from pathlib import Path
import shlex

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('source', type=Path)
parser.add_argument('output', type=Path)
for name in ('bash', 'perl', 'coreutils', 'microhs', 'cpphs', 'directory', 'old-time', 'old-locale', 'array', 'containers'):
    parser.add_argument('--' + name, required=True)
args = parser.parse_args()
source, output = args.source.resolve(), args.output.resolve()
bin_dir = output / 'bin'
bin_dir.mkdir()
def script(name, text):
    p = bin_dir / name
    p.write_text('#!' + args.bash + '\nset -eu\n' + text)
    p.chmod(0o755)
def prefix(name):
    return 'executable="$(' + shlex.quote(args.coreutils + '/bin/readlink') + ' -f -- "$0")"\n' + \
           'prefix="${executable%/bin/' + name + '}"\n'
script('ghc-bootstrap', prefix('ghc-bootstrap') +
       'exec "$prefix/libexec/ghc-bootstrap/ghc-hosted" "-B$prefix/lib/ghc-bootstrap" "$@"\n')
paths = [args.array + '/lib/array-mhs/src', args.containers + '/lib/containers-bootstrap/src',
         args.directory + '/lib/ghc-directory-bootstrap/src', args.old_time + '/lib/old-time-bootstrap/src',
         args.old_locale + '/lib/old-locale-bootstrap/src', args.microhs + '/lib']
command = [args.microhs + '/bin/mhs', '-a', '-i', '-i.']
flags = ['-i' + p for p in paths]
# Consumers compile actual installed compiler modules with the same declared
# native interface; no handwritten FFI comb table or installed replacement code.
options = ['-optc', '-fwrapv', '-optc', '-D_GNU_SOURCE', '-optc', '-I' + args.directory + '/include/ghc-directory-bootstrap',
           '-optc', '-I' + args.old_time + '/include/old-time-bootstrap',
           '-optc', '-include', '-optc', 'tvp_ghc_directory.h',
           '-optc', '-include', '-optc', 'HsTime.h',
           '-optc', '-include']
text = prefix('mhs-ghc-bootstrap')
text += 'export MHSCPPHS=' + shlex.quote(args.cpphs + '/bin/cpphs') + '\n'
text += 'exec ' + shlex.join(command) + ' "-i$prefix/lib/ghc-bootstrap/compiler" ' + shlex.join(flags + options)
text += ' -optc "$prefix/include/ghc-bootstrap/tvp-host-ffi.h" -optl -Wl,--whole-archive '
text += '-optl "$prefix/lib/ghc-bootstrap/libghchost.a" '
text += shlex.join(['-optl', args.directory + '/lib/ghc-directory-bootstrap/libghcdirectory.a',
                    '-optl', args.old_time + '/lib/old-time-bootstrap/liboldtime.a',
                    '-optl', '-Wl,--no-whole-archive']) + ' "$@"\n'
script('mhs-ghc-bootstrap', text)
support = output / 'lib/ghc-bootstrap'
# Empty means no target library is installed. It must not pretend to contain
# native base/RTS interfaces before those have been built by this compiler.
(support / 'package.conf').write_text('[]\n')
for directory, name in [('mangler', 'ghc-asm'), ('split', 'ghc-split')]:
    text = (source / 'ghc/driver' / directory / (name + '.lprl')).read_text()
    inside = False
    lines = ['$TARGETPLATFORM = "x86_64-unknown-linux";\n']
    for line in text.splitlines(True):
        if line.strip() == '\\begin{code}': inside = True
        elif line.strip() == '\\end{code}': inside = False
        elif inside: lines.append(line)
    assert not inside
    target = support / name
    target.write_text('#!' + args.perl + '\n' + ''.join(lines))
    target.chmod(0o755)
(output / 'share/ghc-bootstrap/source-paths').write_text('\n'.join(paths) + '\n')
