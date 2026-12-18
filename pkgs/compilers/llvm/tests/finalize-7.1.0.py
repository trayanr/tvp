"""Focused finalization fixtures; no LLVM compilation or upstream suite."""
import importlib.util
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

CC, READELF, PATCHELF = sys.argv[1:]
sys.argv[1:] = []
LLVM = Path(__file__).resolve().parents[1]
PKGS = LLVM.parents[1]
loader = importlib.util.spec_from_file_location('llvm7_finalize', LLVM / 'native/finalize-7.1.0.py')
module = importlib.util.module_from_spec(loader)
loader.loader.exec_module(module)
CONFIG = {
    'rubyFinalizer': str(PKGS / 'runtimes/ruby/owned/finalize.py'),
    'archiveFinalizer': str(PKGS / 'libraries/libxml2/ordinary/finalize.py'),
    'archiveElfFinalizer': str(PKGS / 'libraries/libxml2/ordinary/elf.py'),
    'readelf': READELF, 'patchelf': PATCHELF,
}
SHARED = str(PKGS / 'runtimes/perl/ordinary/elf-finalize.py')


class Finalization(unittest.TestCase):
    def setUp(self):
        self.work = tempfile.TemporaryDirectory(prefix='llvm7-finalization-fixture-')
        self.addCleanup(self.work.cleanup)
        self.base = Path(self.work.name)
        self.root = self.base / ('installed-' + 'x' * 40)
        self.root.mkdir()
        self.old = '/nix/store/' + 'a' * 32 + '-' + 'x' * (len(str(self.root)) - 44)
        self.assertEqual(len(self.old), len(str(self.root)))

    def compile(self, name, static):
        source = self.base / (name + '.c')
        if static:
            text = ('const char installed[] = "' + self.old + '/include";\n'
                    'void _start(void) { __asm__ volatile('
                    '"mov $60, %rax; xor %rdi, %rdi; syscall"); }\n')
            flags = ['-nostdlib', '-static', '-no-pie', '-Wl,-e,_start']
        else:
            text = 'int main(void) { return 42; }\n'
            flags = ['-Wl,-rpath,' + self.old + '/lib']
        source.write_text(text)
        path = self.root / name
        subprocess.run([CC, str(source), *flags, '-o', str(path)], check=True, capture_output=True)
        return path

    def finish(self):
        module.finalize(CONFIG, str(self.root), self.old, SHARED)

    def test_static_executable_repairs_paths_without_patchelf(self):
        path = self.compile('llvm-go', True)
        original = path.read_bytes()
        self.assertFalse(module.has_dynamic_section(original))
        self.assertNotEqual(subprocess.run([PATCHELF, '--print-rpath', str(path)],
                                          capture_output=True).returncode, 0)
        real_run = subprocess.run
        def run(args, **kw):
            self.assertNotEqual(args[0], PATCHELF, 'static ELF must not invoke patchelf')
            return real_run(args, **kw)
        with patch.object(module.subprocess, 'run', side_effect=run):
            self.finish()
        self.assertEqual(path.read_bytes(), original.replace(self.old.encode(), str(self.root).encode()))
        self.assertEqual(subprocess.run([str(path)], timeout=5).returncode, 0)

    def test_dynamic_executable_still_repairs_rpath(self):
        path = self.compile('llvm-tool', False)
        self.assertTrue(module.has_dynamic_section(path.read_bytes()))
        before = subprocess.run([PATCHELF, '--print-rpath', str(path)],
                                check=True, capture_output=True).stdout.decode().strip()
        self.finish()
        rpath = subprocess.run([PATCHELF, '--print-rpath', str(path)],
                               check=True, capture_output=True).stdout.decode().strip()
        self.assertEqual(rpath, before.replace(self.old, str(self.root)))
        self.assertIn(str(self.root) + '/lib', rpath.split(':'))
        self.assertEqual(subprocess.run([str(path)], timeout=5).returncode, 42)

    def test_dynamic_inspection_error_keeps_whole_tree_unchanged(self):
        static = self.compile('a-static', True)
        dynamic = self.compile('z-dynamic', False)
        original = {p: p.read_bytes() for p in (static, dynamic)}
        real_run = subprocess.run
        def run(args, **kw):
            if args[:2] == [PATCHELF, '--print-rpath']:
                raise subprocess.CalledProcessError(1, args, stderr=b'fixture dynamic inspection failure')
            return real_run(args, **kw)
        with patch.object(module.subprocess, 'run', side_effect=run), self.assertRaises(subprocess.CalledProcessError):
            self.finish()
        self.assertEqual({p: p.read_bytes() for p in original}, original)

    def test_truncated_headers_and_program_ranges_are_rejected(self):
        data = self.compile('static', True).read_bytes()
        bad = bytearray(data)
        struct.pack_into('<Q', bad, 32, len(data) - 1)
        for value in (b'\x7fELF', data[:63], bytes(bad)):
            with self.subTest(length=len(value)), self.assertRaises(ValueError):
                module.has_dynamic_section(value)

    def test_missing_dynamic_segment_or_section_is_rejected(self):
        data = self.compile('dynamic', False).read_bytes()
        phoff, shoff = struct.unpack_from('<QQ', data, 32)
        _, phsize, phnum, shsize, shnum, _ = struct.unpack_from('<HHHHHH', data, 52)
        for offset, width, count, kind in ((phoff, phsize, phnum, 2), (shoff, shsize, shnum, 6)):
            bad = bytearray(data)
            for i in range(count):
                pos = offset + width * i + (4 if kind == 6 else 0)
                if struct.unpack_from('<I', bad, pos)[0] == kind:
                    struct.pack_into('<I', bad, pos, 0)
            with self.assertRaises(ValueError):
                module.has_dynamic_section(bytes(bad))

    def test_static_with_interpreter_is_rejected(self):
        data = bytearray(self.compile('static', True).read_bytes())
        phoff = struct.unpack_from('<Q', data, 32)[0]
        _, phsize, phnum = struct.unpack_from('<HHH', data, 52)
        for i in range(phnum):
            pos = phoff + phsize * i
            if struct.unpack_from('<I', data, pos)[0] != 1:
                struct.pack_into('<I', data, pos, 3)
                break
        else:
            self.fail('fixture lacks a non-load segment')
        with self.assertRaises(ValueError):
            module.has_dynamic_section(bytes(data))


if __name__ == '__main__':
    unittest.main()
