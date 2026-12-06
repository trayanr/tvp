"""Keep Rust 1.100.1 host-library bytes and declared self RPATHs unchanged.

LLVM and rustc_driver have distinct pinned upstream search paths. Satisfy those
paths with declared runtime providers without rewriting or stripping the host
libraries. Never apply this operation to the target sysroot.
"""
import os
from pathlib import Path
import sys
sys.path.insert(0, sys.argv[3])
from common import elf, invocation, store_directories, tool

root, config = invocation()
providers = store_directories(config['libraries'])
expected = {'libdl.so.2', 'libgcc_s.so.1', 'librt.so.1', 'libpthread.so.0',
            'libc.so.6', 'libm.so.6', 'libz.so.1', 'ld-linux-x86-64.so.2'}
expected_rpaths = {
    'libLLVM.so.23.1-rust-1.100.1-stable':
        '$ORIGIN/../lib:$ORIGIN/../lib/x86_64-unknown-linux-gnu',
    'librustc_driver-4f6ebaf8368ebbbd.so': '$ORIGIN/../lib',
}
seen_libraries = set()
needed = set()
for path in sorted((root / 'lib').iterdir()):
    if path.is_dir():
        continue
    if path.is_symlink() or path.stat().st_nlink != 1:
        raise ValueError(f'unsupported host library inode: {path}')
    kind = elf(path, config['readelf'])
    if kind is None and path.name == 'libLLVM-23-rust-1.100.1-stable.so' and path.read_bytes() == b'INPUT(libLLVM.so.23.1-rust-1.100.1-stable)\n':
        continue  # Upstream's exact linker script is a compiler resource.
    if kind is None or not kind[0]:
        raise ValueError(f'expected host shared ELF: {path}')
    if path.name not in expected_rpaths:
        raise ValueError(f'host library inventory changed: {path.name}')
    if tool(config['patchelf'], '--print-rpath', path).strip() != expected_rpaths[path.name]:
        raise ValueError(f'pinned host self RPATH changed: {path.name}')
    seen_libraries.add(path.name)
    needed.update(tool(config['patchelf'], '--print-needed', path).splitlines())
if seen_libraries != set(expected_rpaths):
    raise ValueError(f'host library inventory changed: {seen_libraries ^ set(expected_rpaths)}')
external = {name for name in needed if not (root / 'lib' / name).is_file()}
if external != expected:
    raise ValueError(f'host runtime inventory changed: {external ^ expected}')
links = []
for name in sorted(external):
    matches = [Path(p) / name for p in providers if (Path(p) / name).is_file()]
    if len(matches) != 1:
        raise ValueError(f'expected one declared provider for {name}: {matches}')
    links.append((name, matches[0]))
for name, provider in links:
    os.symlink(str(provider), root / 'lib' / name)
