"""Fetch a hash-pinned upstream release archive into a new, empty directory.

Archive and extracted-file hashes identify the build source; no Git clone is used.
"""
from pathlib import Path
import hashlib
import io
import json
import shutil
import sys
import tarfile
import tempfile
import urllib.request

VERSION = '4.33'
URL = 'https://deb.debian.org/debian/pool/main/libe/libev/libev_4.33.orig.tar.gz'
SHA256 = '507eb7b8d1015fbec5b935f34ebed15bf346bed04a11ab82b8eee848c4205aea'
TOP = 'libev-4.33'


def main():
    source, output = (Path(p).resolve() for p in sys.argv[1:3])
    assert sys.argv[3] == VERSION
    assert source.is_dir() and not any(source.iterdir()), 'Source directory must be empty'
    with urllib.request.urlopen(URL, timeout=90) as response:
        archive = response.read()
    assert hashlib.sha256(archive).hexdigest() == SHA256, 'Release archive hash mismatch'
    evidence = output / 'native-tests'
    evidence.mkdir(parents=True, exist_ok=True)
    (evidence / (TOP + '.source.tar')).write_bytes(archive)
    with tempfile.TemporaryDirectory(prefix='native-release-') as temp:
        stage = Path(temp)
        hashes = {}
        with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
            for member in tar:
                relative = Path(member.name)
                assert not relative.is_absolute() and '..' not in relative.parts and relative.parts[0] == TOP
                target = stage / relative
                if member.isdir():
                    target.mkdir(parents=True, exist_ok=True)
                    continue
                assert member.isfile(), 'Unexpected non-regular release entry: ' + member.name
                target.parent.mkdir(parents=True, exist_ok=True)
                data = tar.extractfile(member).read()
                target.write_bytes(data)
                target.chmod(member.mode & 0o777)
                hashes[str(relative.relative_to(TOP))] = hashlib.sha256(data).hexdigest()
        assert hashes
        assert not any(source.iterdir()), 'Source directory changed during download'
        shutil.copytree(stage / TOP, source, dirs_exist_ok=True)
    (evidence / 'release-source.json').write_text(json.dumps(dict(
        version=VERSION, url=URL, archive_sha256=SHA256,
        source_files_sha256=hashes,
        scope='Build source is the hash-pinned upstream release archive hosted by Debian; no Git bootstrap.'), indent=2) + '\n')
    print('Using pinned release source:', URL, SHA256, flush=True)

if __name__ == '__main__':
    main()
