#!/usr/bin/env python3
"""Record Cargo's real results; never convert failures or zero coverage to success."""
from pathlib import Path
import json
import re
import sys

output = Path(sys.argv[1])
workspace_exit, workspace_tee, binding_exit, binding_tee = map(int, sys.argv[2:])
pattern = re.compile(
    r"test result: (?:ok|FAILED)\. (\d+) passed; (\d+) failed; (\d+) ignored; "
    r"(\d+) measured; (\d+) filtered out"
)


def result(filename, exit_code, tee_exit):
    matches = [tuple(map(int, row)) for row in pattern.findall((output / filename).read_text(errors="replace"))]
    return dict(exit_code=exit_code, tee_exit=tee_exit, completed_targets=len(matches),
                **{name: sum(row[i] for row in matches)
                   for i, name in enumerate(("passed", "failed", "ignored", "measured", "filtered_out"))})


workspace = result("workspace-tests.log", workspace_exit, workspace_tee)
binding = result("cargo-test.log", binding_exit, binding_tee)
passed = all(r["exit_code"] == r["tee_exit"] == r["failed"] == r["filtered_out"] == 0
             for r in (workspace, binding))
passed = passed and (workspace["passed"], workspace["ignored"], workspace["completed_targets"]) == (618, 24, 58)
passed = passed and (binding["passed"], binding["ignored"], binding["completed_targets"]) == (4, 0, 2)
receipt = dict(passed=passed, version="1.3.2", workspace=workspace, binding=binding,
               scope="Unmodified upstream Linux CI test selection; upstream ignored tests remain ignored. Separate from installed-wheel smoke checks.")
(output / "native-results.json").write_text(json.dumps(receipt, indent=2) + "\n")
print(json.dumps(receipt, indent=2))
raise SystemExit(0 if passed else 1)
