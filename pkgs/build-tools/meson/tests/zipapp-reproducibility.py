"""Exercise the production ZIP normalizer against variable real zipapps."""
import os
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import time
import zipapp
import zipfile


PAYLOADS = {
    '__main__.py': b'from package.answer import answer\nassert answer() == 42\nprint("fixture-ok")\n',
    'package/__init__.py': b'',
    'package/answer.py': b'def answer():\n    return 42\n',
    'package/data.txt': b'unchanged payload\x00\xff\n',
}
EPOCH = 1720000001


def archive(path, reverse, timestamp, timezone):
    """Use upstream's stdlib writer, including its traversal and stat metadata."""
    source = path.with_suffix('.source')
    source.mkdir()
    (source / 'package').mkdir()
    names = list(PAYLOADS)
    if reverse:
        names.reverse()
    for name in names:
        child = source / name
        child.write_bytes(PAYLOADS[name])
        child.chmod(0o755 if name == '__main__.py' else 0o644)
    for child in [source, *source.rglob('*')]:
        if child.is_dir():
            child.chmod(0o755)
        os.utime(child, (timestamp, timestamp))
    previous = os.environ.get('TZ')
    try:
        os.environ['TZ'] = timezone
        time.tzset()
        zipapp.create_archive(source, target=path, compressed=True)
    finally:
        if previous is None:
            os.environ.pop('TZ', None)
        else:
            os.environ['TZ'] = previous
        time.tzset()


def contents(path):
    with zipfile.ZipFile(path) as value:
        assert value.testzip() is None
        entries = value.infolist()
        assert len({entry.filename for entry in entries}) == len(entries)
        return {
            entry.filename: (value.read(entry), entry.external_attr, entry.compress_type)
            for entry in entries
        }


def normalize(helper, path, epoch, timezone='UTC0'):
    environment = dict(os.environ)
    environment['TZ'] = timezone
    if epoch is None:
        environment.pop('SOURCE_DATE_EPOCH', None)
    else:
        environment['SOURCE_DATE_EPOCH'] = str(epoch)
    return subprocess.run(
        [sys.executable, '-B', str(helper), str(path)],
        env=environment, capture_output=True, text=True,
    )


def canonical(path, epoch):
    expected = time.gmtime(max(epoch, 315532800))[:6]
    # ZIP records seconds in two-second units.
    expected = (*expected[:5], expected[5] // 2 * 2)
    assert path.read_bytes().startswith(b'PK\x03\x04')
    with zipfile.ZipFile(path) as value:
        entries = value.infolist()
        assert [entry.filename for entry in entries] == sorted(entry.filename for entry in entries)
        assert all(entry.date_time == expected for entry in entries)
        assert all(entry.compress_type == zipfile.ZIP_DEFLATED for entry in entries if not entry.is_dir())
        for name, payload in PAYLOADS.items():
            assert value.read(name) == payload
        assert stat.S_IMODE(value.getinfo('__main__.py').external_attr >> 16) == 0o755
        assert stat.S_IMODE(value.getinfo('package/answer.py').external_attr >> 16) == 0o644
    result = subprocess.run(
        [sys.executable, '-I', '-B', str(path)], capture_output=True, text=True, check=True,
    )
    assert result.stdout == 'fixture-ok\n'


def main(helper):
    with tempfile.TemporaryDirectory() as temporary:
        root = Path(temporary)
        first, second = root / 'first.pyz', root / 'second.pyz'
        archive(first, False, 946684800, 'UTC0')
        archive(second, True, 1700000000, 'EST5EDT')
        first_raw, second_raw = first.read_bytes(), second.read_bytes()
        assert first_raw != second_raw, 'fixture must expose the original reproducibility defect'
        original = contents(first)
        assert contents(second) == original
        for path, timezone in ((first, 'UTC0'), (second, 'EST5EDT')):
            result = normalize(helper, path, EPOCH, timezone)
            assert result.returncode == 0, result.stderr
            canonical(path, EPOCH)
            assert contents(path) == original
        assert first.read_bytes() == second.read_bytes()
        once = first.read_bytes()
        result = normalize(helper, first, EPOCH)
        assert result.returncode == 0, result.stderr
        assert first.read_bytes() == once, 'normalization must be idempotent'

        clamped = root / 'clamped.pyz'
        clamped.write_bytes(first_raw)
        result = normalize(helper, clamped, 0)
        assert result.returncode == 0, result.stderr
        canonical(clamped, 0)
        assert contents(clamped) == original

        for epoch in (-1, None):
            invalid = root / 'invalid.pyz'
            invalid.write_bytes(first_raw)
            result = normalize(helper, invalid, epoch)
            assert result.returncode != 0, 'invalid source epoch must fail'
            assert invalid.read_bytes() == first_raw, 'validation must precede writing'

        prefixed = root / 'bound.pyz'
        bound = b'#!/an/explicit/python\n' + first_raw
        prefixed.write_bytes(bound)
        result = normalize(helper, prefixed, EPOCH)
        assert result.returncode != 0, 'the production artifact must remain a neutral ZIP'
        assert prefixed.read_bytes() == bound
    print('zipapp-reproducible')


if __name__ == '__main__':
    main(Path(sys.argv[1]).resolve(strict=True))
