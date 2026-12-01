"""Make the upstream neutral Meson ZIP independent of build-clock metadata."""
import datetime
import io
import os
from pathlib import Path
import sys
import zipfile


def normalize(path, epoch):
    if epoch < 0:
        raise ValueError('expected nonnegative SOURCE_DATE_EPOCH')
    # ZIP dates start in 1980. Use UTC rather than the builder's timezone.
    date = datetime.datetime.fromtimestamp(max(epoch, 315532800), datetime.timezone.utc)
    data = path.read_bytes()
    if not data.startswith(b'PK\x03\x04'):
        raise ValueError('expected neutral ZIP, before interpreter binding')
    result = io.BytesIO()
    with zipfile.ZipFile(io.BytesIO(data)) as source, zipfile.ZipFile(result, 'w') as target:
        entries = source.infolist()
        if len({entry.filename for entry in entries}) != len(entries):
            raise ValueError('duplicate ZIP members')
        for entry in sorted(entries, key=lambda item: item.filename):
            # Upstream chooses the payload, permissions and compression. Only
            # container ordering and filesystem timestamp metadata are replaced.
            info = zipfile.ZipInfo(entry.filename, date.timetuple()[:6])
            info.compress_type = entry.compress_type
            info.create_system = entry.create_system
            info.external_attr = entry.external_attr
            target.writestr(info, source.read(entry))
    path.write_bytes(result.getvalue())


if __name__ == '__main__':
    normalize(Path(sys.argv[1]), int(os.environ['SOURCE_DATE_EPOCH']))
