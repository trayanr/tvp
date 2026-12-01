"""Check retained JDK assembly inputs ignore build-machine bookkeeping."""
import importlib.util
import io
import json
import os
from pathlib import Path
import tarfile
from tempfile import TemporaryDirectory
from unittest.mock import patch
import zipfile
import sys


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def jar():
    stream = io.BytesIO()
    with zipfile.ZipFile(stream, 'w') as archive:
        entry = zipfile.ZipInfo('Demo.class', date_time=(2000, 1, 1, 0, 0, 0))
        archive.writestr(entry, b'\xca\xfe\xba\xbecompiled-demo')
    return stream.getvalue()


def main():
    state = load('jdk_assembly_state', sys.argv[1])
    assembly = load('jdk_assembly', sys.argv[2])
    epoch = 123456789
    with TemporaryDirectory() as temporary:
        work = Path(temporary)
        root = work / 'source'
        build = root / 'build/conf'
        payload = {
            'make/CreateJmods.gmk': b'# native packaging fixture\n',
            'make/Images.gmk': b'# native image fixture\n',
            'make/common/dummy.gmk': b'# shared packaging fixture\n',
            'src/java.base/share/classes/module-info.java': b'module java.base {}\n',
            'src/java.base/share/legal/' + 'long-license-' * 12: b'legal payload\n',
            'build/conf/jdk/modules/java.base/module-info.class': b'\xca\xfe\xba\xbemodule',
            'build/conf/jdk/release': b'JAVA_VERSION="21.0.13"\n',
            'build/conf/support/src.zip': jar(),
            'build/conf/support/modules_libs/java.base/libnative.so': b'\x7fELFnative-library',
            'build/conf/support/modules_cmds/java.base/java': b'\x7fELFnative-command',
            'build/conf/support/demos/image/demo/demo.jar': jar(),
            'build/conf/support/modules_libs/java.base/_the.keep': b'retained unrelated file\n',
            'build/conf/support/link_opt/classlist': b'java/lang/Object\n',
            'build/conf/support/link_opt/default_jli_trace.txt': b'@lambda-form-invoker stable\n',
        }
        for name, data in payload.items():
            target = root / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
        command = build / 'support/modules_cmds/java.base/java'
        command.chmod(0o755)
        command.with_name('java-alias').symlink_to('java')
        library = build / 'support/modules_libs/java.base/libnative.so'
        os.link(library, library.with_name('libnative-alias.so'))
        ignored_source = root / 'src/java.base/share/native/not-an-assembly-input.c'
        ignored_source.parent.mkdir(parents=True)
        ignored_source.write_bytes(b'implementation source is not retained\n')

        def capture(index, semantic='-DSELECTED_FEATURE=1'):
            (build / 'spec.gmk').write_text(
                '# Configured build-time-' + str(index) + ' to build\n'
                "# using 'configure --with-jobs=" + str(8 + index) + "'\n"
                'CONFIGURE_COMMAND_LINE:=--with-jobs=' + str(8 + index) + '\n'
                'NUM_CORES:=' + str(8 + index) + '\n'
                'MEMORY_SIZE:=' + str(30000 + index) + '\n'
                'JOBS?=' + str(8 + index) + '\n'
                'OS_VERSION_MAJOR:=6\n'
                'OS_VERSION_MINOR:=' + str(8 + index) + '\n'
                'OS_VERSION_MICRO:=' + str(index) + '\n'
                'SOURCE_DATE:=123456789\n'
                'SOURCE_DATE_ISO_8601:=1973-11-29T21:33:09Z\n'
                'TOPDIR:=' + str(root) + '\n'
                'SEMANTIC_FLAG:=' + semantic + '\n'
            )
            scratch = [
                'support/link_opt/classlist.raw',
                'support/link_opt/classlist.raw.2',
                'support/link_opt/classlist.interim',
                'support/link_opt/classlist.jsa',
                'support/demos/image/demo/_the.demo.jar_contents',
                'support/modules_libs/java.base/_the.jrt-fs.jar_contents',
            ]
            for name in scratch:
                (build / name).write_bytes(('private bookkeeping ' + str(index)).encode())
            for path in [root, *root.rglob('*')]:
                os.utime(path, ns=(1000000000 + index, 2000000000 + index),
                         follow_symlinks=False)
            destination = work / ('capture-' + str(index))
            original = tarfile.TarFile.gettarinfo

            def worker_metadata(archive, *args, **kwargs):
                info = original(archive, *args, **kwargs)
                info.uid, info.gid = 1000 + index, 100 + index
                info.uname, info.gname = 'worker-' + str(index), 'group-' + str(index)
                return info

            with patch.dict(os.environ, {'SOURCE_DATE_EPOCH': str(epoch)}), \
                 patch.object(tarfile.TarFile, 'gettarinfo', worker_metadata):
                state.save(root, destination, 'conf')
            return destination

        first = capture(0)
        second = capture(1)
        assert (first / 'products.tar').read_bytes() == (second / 'products.tar').read_bytes(), \
            'worker metadata or private bookkeeping changed the retained archive'
        assert (first / 'layout.json').read_bytes() == (second / 'layout.json').read_bytes()
        with tarfile.open(first / 'products.tar') as archive:
            members = archive.getmembers()
            names = {member.name for member in members}
            assert names == set(json.loads((first / 'layout.json').read_text())['members'])
            for member in members:
                assert (member.uid, member.gid, member.uname, member.gname, member.mtime) == \
                    (0, 0, '', '', epoch), member.name
                assert not {'mtime', 'atime', 'ctime'} & member.pax_headers.keys(), member.name
            for name, data in payload.items():
                assert archive.extractfile(name).read() == data, name
            assert 'src/java.base/share/native/not-an-assembly-input.c' not in names
            assert not any('/link_opt/classlist.' in name for name in names)
            assert not any(name.endswith('.jar_contents') for name in names)
            spec = archive.extractfile('build/conf/spec.gmk').read().decode()
            assert 'SEMANTIC_FLAG:=-DSELECTED_FEATURE=1\n' in spec
            assert 'TOPDIR:=' + str(root) + '\n' in spec
            assert 'SOURCE_DATE:=123456789\n' in spec
            assert 'SOURCE_DATE_ISO_8601:=1973-11-29T21:33:09Z\n' in spec
            assert 'CONFIGURE_COMMAND_LINE' not in spec and 'MEMORY_SIZE' not in spec
            assert 'OS_VERSION_' not in spec and '# Configured ' not in spec

        restored = work / 'restored'
        assembly.restore(first, restored)
        for name, data in payload.items():
            assert (restored / name).read_bytes() == data, name
        restored_command = restored / command.relative_to(root)
        assert restored_command.stat().st_mode & 0o111 == 0o111
        assert restored_command.with_name('java-alias').is_symlink()
        assert os.readlink(restored_command.with_name('java-alias')) == 'java'
        restored_library = restored / library.relative_to(root)
        assert os.path.samefile(restored_library, restored_library.with_name('libnative-alias.so'))
        restored_spec = (restored / 'build/conf/spec.gmk').read_text()
        assert 'TOPDIR:=' + str(restored) + '\n' in restored_spec
        assert str(root) not in restored_spec

        changed = capture(2, semantic='-DSELECTED_FEATURE=2')
        assert (first / 'products.tar').read_bytes() != (changed / 'products.tar').read_bytes(), \
            'a semantic packaging change was hidden'

    print('assembly-reproducible')


if __name__ == '__main__':
    main()
