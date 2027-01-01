"""Backport upstream POSIX monotonic-timer state initialization."""
from pathlib import Path
import hashlib
import json
import sys

source, output = Path(sys.argv[1]), Path(sys.argv[2])
path = source / 'evutil_time.c'
before = path.read_bytes()
old = b'\tstruct timespec\tts;\n\n#ifdef CLOCK_MONOTONIC_COARSE\n'
new = b'\tstruct timespec\tts;\n\n\tmemset(base, 0, sizeof(*base));\n\n#ifdef CLOCK_MONOTONIC_COARSE\n'
assert before.count(old) == 1, 'Unexpected POSIX timer initialization'
after = before.replace(old, new)
path.write_bytes(after)
output = output / 'native-tests'
output.mkdir(parents=True, exist_ok=True)
(output / 'monotonic-initialization.json').write_text(json.dumps(dict(
    reference='https://github.com/libevent/libevent/commit/317911a1a02ee13b759042a778adf55592a7d233',
    scope='Initialize POSIX fallback adjustment and last-time state, matching upstream. Timing assertions and all tests remain unchanged.',
    before_sha256=hashlib.sha256(before).hexdigest(),
    after_sha256=hashlib.sha256(after).hexdigest()), indent=2) + '\n')
