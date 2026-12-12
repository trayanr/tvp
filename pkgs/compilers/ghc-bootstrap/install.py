"""Install the hosted compiler's relocatable entry points and original drivers."""
import argparse
from pathlib import Path
import shlex

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('source', type=Path)
parser.add_argument('output', type=Path)
for name in ('bash', 'perl', 'coreutils', 'microhs', 'cpphs'):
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
compatibility_trees = ['hsboot', 'shims', 'common', 'shims-ghc', 'shims-h98']
paths = [args.microhs + '/lib']
command = [args.microhs + '/bin/mhs', '-a', '-XCPP', '-i', '-i.']
# Original reference shims precede the compiler modules, as in stage1.nix.
# __GLASGOW_HASKELL__=408 selects the historical API only: the source inventory
# records MicroHs as the actual host and the independently measured target ABI.
flags = ['-D__HASKELL__=98', '-D__HASKELL1__=5', '-D__GLASGOW_HASKELL__=408',
         '-D__HASKELL98__', '-D__CONCURRENT_HASKELL__', '-DOMIT_NATIVE_CODEGEN']
options = ['-optc', '-fwrapv', '-optc', '-D_GNU_SOURCE']
text = prefix('mhs-ghc-bootstrap')
text += 'export MHSCPPHS=' + shlex.quote(args.cpphs + '/bin/cpphs') + '\n'
text += 'exec ' + shlex.join(command + flags)
for tree in compatibility_trees:
    text += ' "-i$prefix/lib/ghc-bootstrap/compatibility/' + tree + '"'
text += ' "-i$prefix/lib/ghc-bootstrap/compiler" ' + shlex.join(['-i' + p for p in paths] + options)
text += ' -optc "-I$prefix/include/ghc-bootstrap"'
text += ' -optc -include -optc "$prefix/include/ghc-bootstrap/tvp-host-ffi.h"'
text += ' -optl -Wl,--whole-archive -optl "$prefix/lib/ghc-bootstrap/libghchost.a"'
text += ' -optl -Wl,--no-whole-archive "$@"\n'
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
