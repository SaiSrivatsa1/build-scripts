"""Replace the bootstrap checkout with a hash-pinned upstream release archive.

The retained Git commit identifies only the bootstrap mirror. The release archive
hash and extracted-file hashes identify the actual native build source.
"""
from pathlib import Path
import hashlib
import io
import json
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request

VERSION = '0.9.10'
URL = 'https://ftp.gnu.org/gnu/libunistring/libunistring-0.9.10.tar.xz'
SHA256 = 'eb8fb2c3e4b6e2d336608377050892b54c3c983b646c561836550863003c05d7'
TOP = 'libunistring-0.9.10'


def main():
    source, output = (Path(p).resolve() for p in sys.argv[1:3])
    assert sys.argv[3] == VERSION
    assert Path(subprocess.check_output(['git', '-C', str(source), 'rev-parse', '--show-toplevel'], text=True).strip()).resolve() == source
    commit = subprocess.check_output(['git', '-C', str(source), 'rev-parse', 'HEAD'], text=True).strip()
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
                # Generated Autotools/gettext files rely on release timestamps.
                os.utime(target, (member.mtime, member.mtime))
                hashes[str(relative.relative_to(TOP))] = hashlib.sha256(data).hexdigest()
        assert hashes
        for child in source.iterdir():
            if child.name == '.git':
                continue
            if child.is_dir() and not child.is_symlink():
                shutil.rmtree(child)
            else:
                child.unlink()
        shutil.copytree(stage / TOP, source, dirs_exist_ok=True)
    (evidence / 'release-source.json').write_text(json.dumps(dict(
        version=VERSION, url=URL, archive_sha256=SHA256,
        bootstrap_git_commit=commit, source_files_sha256=hashes,
        archive_member_mtimes_preserved=True,
        scope='Build source is the pinned release archive, not the retained bootstrap Git tree.'), indent=2) + '\n')
    print('Using pinned release source:', URL, SHA256, flush=True)

if __name__ == '__main__':
    main()
