"""Create keys/device_keys.json with a random secret for every sample device (DEV ONLY).

    python scripts/make_dev_keys.py

The file is ignored by Git. Each student makes their own. Flash the same secret into the matching ESP32
(or use fake_robot.py, which reads this file). In production keys live in a real key store, not a file.
"""
import json
import secrets
from pathlib import Path

DEVICES = [f"SWI-D1-000{i}" for i in range(1, 6)] + [f"SWI-D2-000{i}" for i in range(1, 6)]

path = Path("keys/device_keys.json")
path.parent.mkdir(exist_ok=True)
keys = json.loads(path.read_text()) if path.exists() else {}
for d in DEVICES:
    keys.setdefault(f"kv://devices/{d}", secrets.token_hex(32))
path.write_text(json.dumps(keys, indent=2))
print(f"Wrote {len(keys)} device keys to {path}")
