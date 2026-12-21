"""Repair the installed LLVM 3.0 LTO ELF names without rebuilding its artifact."""
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess
import sys
import tempfile


def command(*args):
    result = subprocess.run(args, check=True, capture_output=True, text=True, timeout=30)
    if result.stderr or (result.stdout and not result.stdout.endswith('\n')):
        raise ValueError(('unexpected tool response', args, result))
    return result.stdout[:-1]


def finalize(root, patchelf, perl):
    root = Path(root)
    mode = command(perl, str(root / 'bin/llvm-config'), '--build-mode')
    if not re.fullmatch(r'(?:Release|Debug|Unoptimized)(?:\+[A-Za-z]+)*', mode):
        raise ValueError(('unexpected LLVM build mode', mode))
    original = '/build/workspace/build/' + mode + '/lib/libLTO.so'
    library = root / 'lib/libLTO.so'
    plugin = root / 'lib/LLVMgold.so'
    for path in (library, plugin):
        if path.parent.is_symlink():
            raise ValueError(('symlinked installed library directory', path))
        info = path.lstat()
        if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
            raise ValueError(('expected singly linked installed ELF', path))
    if command(patchelf, '--print-soname', str(library)) != '':
        raise ValueError('LLVM 3.0 libLTO unexpectedly already has a SONAME')
    needed = command(patchelf, '--print-needed', str(plugin)).splitlines()
    if needed.count(original) != 1 or 'libLTO.so' in needed:
        raise ValueError(('unexpected LLVMgold LTO dependency', needed, original))
    library_needed = command(patchelf, '--print-needed', str(library)).splitlines()
    # Validate both edited payloads before changing the installed tree.
    with tempfile.TemporaryDirectory(prefix='llvm30-lto-') as work:
        staged_library = Path(work) / library.name
        staged_plugin = Path(work) / plugin.name
        shutil.copyfile(library, staged_library)
        shutil.copyfile(plugin, staged_plugin)
        subprocess.run([patchelf, '--set-soname', 'libLTO.so', str(staged_library)],
                       check=True, capture_output=True, timeout=30)
        subprocess.run([patchelf, '--replace-needed', original, 'libLTO.so',
                        str(staged_plugin)], check=True, capture_output=True, timeout=30)
        if command(patchelf, '--print-soname', str(staged_library)) != 'libLTO.so':
            raise ValueError('libLTO SONAME repair failed')
        if command(patchelf, '--print-needed', str(staged_library)).splitlines() != library_needed:
            raise ValueError('libLTO dependencies changed')
        expected = ['libLTO.so' if name == original else name for name in needed]
        if command(patchelf, '--print-needed', str(staged_plugin)).splitlines() != expected:
            raise ValueError('LLVMgold dependency repair failed')
        for path, staged in ((library, staged_library), (plugin, staged_plugin)):
            info = path.stat()
            try:
                path.chmod(stat.S_IMODE(info.st_mode) | stat.S_IWUSR)
                with staged.open('rb') as source, path.open('r+b') as target:
                    shutil.copyfileobj(source, target)
                    target.truncate()
            finally:
                path.chmod(stat.S_IMODE(info.st_mode))
                os.utime(path, ns=(info.st_atime_ns, info.st_mtime_ns))


if __name__ == '__main__':
    finalize(*sys.argv[1:4])
