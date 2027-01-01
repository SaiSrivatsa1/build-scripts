"""Replace only ICU test-loader calls removed from modern Python; retain assertions."""
from pathlib import Path
import ast
import hashlib
import json
import subprocess
import sys

source, output = map(lambda p: Path(p).resolve(), sys.argv[1:])
output.mkdir(parents=True, exist_ok=True)
changed = []
for path in sorted((source / 'icu4c/source/python/icutools/databuilder/test').glob('*.py')):
    text = path.read_text()
    calls = [node for node in ast.walk(ast.parse(text)) if isinstance(node, ast.Call)
             and isinstance(node.func, ast.Attribute) and node.func.attr == 'makeSuite'
             and isinstance(node.func.value, ast.Name) and node.func.value.id == 'unittest']
    if not calls:
        continue
    assert all(len(node.args) == 1 and not node.keywords for node in calls), path
    assert text.count('unittest.makeSuite(') == len(calls), path
    updated = text.replace('unittest.makeSuite(', 'unittest.defaultTestLoader.loadTestsFromTestCase(')
    ast.parse(updated)
    path.write_text(updated)
    changed.append({'file': path.relative_to(source).as_posix(), 'loader_calls': len(calls)})
assert changed, 'Expected pinned ICU release test-loader calls were not found'
patch = subprocess.check_output(['git', '-C', str(source), 'diff', '--', 'icu4c/source/python/icutools/databuilder/test'], text=True)
(output / 'test-loader.patch').write_text(patch)
(output / 'test-loader-adaptation.json').write_text(json.dumps({'scope': 'Test discovery API replacement only; no assertions removed or tests skipped.', 'changes': changed}, indent=2) + '\n')

# Backport the two missing fixture operations present in ICU release-74-1.
# ICU 73 otherwise compares today's Hebrew year with an always-false oracle.
calendar_path = source / 'icu4c/source/test/intltest/caltest.cpp'
before = calendar_path.read_text()
start = before.index('void CalendarTest::TestHebrewCalendarInTemporalLeapYear() {')
end = before.index('void CalendarTest::RunIslamicCalendarInTemporalLeapYearTest(', start)
original = before[start:end]
assert hashlib.sha256(original.encode()).hexdigest() == '762f5d6833262e050c5723abc7bd12719160b7c185e711c12b8ec5a20d265346', 'Unexpected ICU 73 Hebrew-calendar fixture'
updated = original
for anchor, replacement in [
    ('         gc.add(UCAL_DATE, incrementDays, status)) {\n',
     '         gc.add(UCAL_DATE, incrementDays, status)) {\n'
     '        cal->setTime(gc.getTime(status), status);\n'),
    ('            // If 10 months after TISHRI is TAMUZ, then it is a leap year.\n',
     '            // If 10 months after TISHRI is TAMUZ, then it is a leap year.\n'
     '            leapTest->add(UCAL_MONTH, 10, status);\n'),
]:
    assert updated.count(anchor) == 1, 'Unexpected Hebrew-calendar fixture'
    updated = updated.replace(anchor, replacement)
assert 'assertEquals("inTemporalLeapYear", hasLeapMonth, actualInLeap);' in updated
after = before[:start] + updated + before[end:]
calendar_path.write_text(after)
(output / 'hebrew-calendar-fixture-adaptation.json').write_text(json.dumps(dict(
    reference='https://github.com/unicode-org/icu/blob/release-74-1/icu4c/source/test/intltest/caltest.cpp',
    scope='Restore Gregorian-to-Hebrew test-date assignment and the ten-month leap-year oracle advance; preserve all iterations and assertions.',
    before_sha256=hashlib.sha256(before.encode()).hexdigest(),
    after_sha256=hashlib.sha256(after.encode()).hexdigest()), indent=2) + '\n')
(output / 'hebrew-calendar-fixture.patch').write_bytes(subprocess.check_output(
    ['git', '-C', str(source), 'diff', '--', 'icu4c/source/test/intltest/caltest.cpp']))
