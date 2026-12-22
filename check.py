from pathlib import Path
from tempfile import TemporaryDirectory
import json
import subprocess

root = Path(__file__).resolve().parent
config = json.loads((root / "check.json").read_text(encoding="utf-8"))
normal = subprocess.run([*config["command"], "sample.json"], cwd=root, check=True,
                        capture_output=True, text=True, timeout=45)
assert json.loads(normal.stdout) == config["expected"], normal.stdout
invalid = subprocess.run([*config["command"], "invalid.json"], cwd=root,
                         capture_output=True, text=True, timeout=45)
assert invalid.returncode == 2 and invalid.stderr, "Malformed input was accepted"
print("Sample output and input validation passed.")

root = Path(__file__).resolve().parent
with TemporaryDirectory() as directory:
    path = Path(directory) / "case.json"
    data = json.loads((root / "sample.json").read_text(encoding="utf-8"))
    data.update({'punches': [{'employee': 'a', 'action': 'in', 'at': '2026-10-01T00:00:00Z'}, {'employee': 'a', 'action': 'out', 'at': '2026-10-01T01:00:30+01:00'}]})
    path.write_text(json.dumps(data), encoding="utf-8")
    args = ['pwsh', '-NoProfile', '-File', 'app.ps1'] + [str(path)]
    actual = json.loads(subprocess.check_output(args, cwd=root, timeout=30))
    assert actual["totalMinutes"] == 0.5, actual
    path.write_text(json.dumps([data]), encoding="utf-8")
    wrapped = subprocess.run(args, cwd=root, capture_output=True, timeout=30)
    assert wrapped.returncode == 2 and not wrapped.stdout and wrapped.stderr

    data['punches'][0]['action'] = ['in']
    path.write_text(json.dumps(data), encoding="utf-8")
    assert subprocess.run(args, cwd=root, capture_output=True, timeout=30).returncode == 2
    data.update({'punches': None})
    path.write_text(json.dumps(data), encoding="utf-8")
    bad = subprocess.run(args, cwd=root, capture_output=True, timeout=30)
    assert bad.returncode == 2 and bad.stderr and not bad.stdout, bad
print("totalMinutes and input validation passed.")
