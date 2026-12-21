"""Keep the full export-set test across GNU nm output-format changes."""
from pathlib import Path
import hashlib
import json
import sys

source, output = Path(sys.argv[1]), Path(sys.argv[2])/'native-tests'
path = source/'test/suites/api/check-exports'
before = path.read_bytes()
old = b'''nm -D $SOFILE >/dev/null >$test_log/symbols 2>/dev/null \\
    || exit 77  # Skip if "nm -D" doesn't seem to work
'''
new = b'''# Retain the original versioned-symbol listing as diagnostic evidence.
nm -D $SOFILE >$test_log/symbols-versioned.log 2>&1 || exit 1
# GNU nm now includes @@VERSION by default; jansson.def contains base names.
# Keep every exported name and the unchanged exact-set comparison below.
nm -D --without-symbol-versions $SOFILE >$test_log/symbols 2>&1 || exit 1
'''
assert before.count(old) == 1, 'Unexpected upstream export-test command'
after = before.replace(old, new)
assert b'cmp -s $test_log/exports $test_log/output' in after
# clang-format 21 requires spaces around these three bitwise operators.
# Change only the reviewed macro whitespace; preserve every non-whitespace
# byte and retain the upstream formatting check itself.
format_changes = {
    'src/dump.c': [(b'((f)&0x1F)', b'((f) & 0x1F)')],
    'src/jansson.h': [(b'((n)&JSON_MAX_INDENT)', b'((n) & JSON_MAX_INDENT)'),
                      (b'(((n)&0x1F) << 11)', b'(((n) & 0x1F) << 11)')],
}
prepared = []
for relative, replacements in format_changes.items():
    original = (source/relative).read_bytes()
    modified = original
    for anchor, replacement in replacements:
        assert modified.count(anchor) == 1, relative
        modified = modified.replace(anchor, replacement)
    assert b''.join(original.split()) == b''.join(modified.split())
    prepared.append((relative, original, modified))
path.write_bytes(after)
for relative, original, modified in prepared:
    (source/relative).write_bytes(modified)
output.mkdir(parents=True, exist_ok=True)
(output/'nm-output-adaptation.json').write_text(json.dumps(dict(
    file='test/suites/api/check-exports', before_sha256=hashlib.sha256(before).hexdigest(),
    after_sha256=hashlib.sha256(after).hexdigest(),
    scope='Request unversioned base names from GNU nm; retain versioned listing and exact expected/exported name comparison. Missing, extra or uninspectable exports still fail.'), indent=2)+'\n')
(output/'macro-format-adaptation.json').write_text(json.dumps(dict(
    scope='Three bitwise-operator whitespace changes only; original expressions and full formatting check retained.',
    files=[dict(file=relative, before_sha256=hashlib.sha256(original).hexdigest(),
                after_sha256=hashlib.sha256(modified).hexdigest())
           for relative, original, modified in prepared]), indent=2)+'\n')
