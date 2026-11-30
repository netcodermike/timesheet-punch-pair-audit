from pathlib import Path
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
