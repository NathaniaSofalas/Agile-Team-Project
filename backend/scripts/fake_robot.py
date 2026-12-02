"""Play the ESP32 robot: sign and upload one water test to the local API.

    python scripts/fake_robot.py                 # robot SWI-D1-0001, normal well water
    python scripts/fake_robot.py --tds-high      # salty well (EC 1900 -> TDS 1235)

Needs: the API running (uvicorn app.main:app --reload), keys/device_keys.json (make_dev_keys.py),
and the sample data loaded. It prints the claim code a family would type to claim the test.
"""
import argparse
import hashlib
import hmac
import json
import secrets
import sys
from datetime import UTC, datetime, timedelta
from pathlib import Path

import httpx

API = "http://localhost:8000"
PATH = "/api/v1/device/tests"


def sign(secret_hex: str, method: str, path: str, ts: str, nonce: str, body: bytes) -> str:
    msg = "\n".join([method, path, ts, nonce, hashlib.sha256(body).hexdigest()]).encode()
    return hmac.new(bytes.fromhex(secret_hex), msg, hashlib.sha256).hexdigest()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--device", default="SWI-D1-0001")
    ap.add_argument("--tds-high", action="store_true")
    a = ap.parse_args()

    keys = json.loads(Path("keys/device_keys.json").read_text())
    secret = keys[f"kv://devices/{a.device}"]
    now = datetime.now(UTC).replace(microsecond=0)
    ec = 1900.0 if a.tds_high else 610.0
    claim_code = f"CLAIM-{secrets.token_hex(3).upper()}"
    test = {
        "test_id": f"WT-{now:%y%m%d%H%M%S}",
        "device_time": now.isoformat().replace("+00:00", "Z"),
        "source_type": "WELL", "intended_use": "DRINKING", "language": "ta", "water_source_id": 1,
        "claim_code_verifier": hashlib.sha256(claim_code.encode()).hexdigest(),
        "claim_expires_at": (now + timedelta(days=7)).isoformat().replace("+00:00", "Z"),
        "measurements": [
            {"parameter": "PH", "value": 7.3, "unit": "pH", "method": "DIRECT", "probe_label": "PH-01"},
            {"parameter": "EC", "value": ec, "unit": "µS/cm", "method": "DIRECT", "probe_label": "EC-01"},
            {"parameter": "TDS", "value": round(ec * 0.65), "unit": "mg/L", "method": "DERIVED", "probe_label": "EC-01",
             "derived_from": "EC", "derivation_version": "EC_TDS_K0.65_DRAFT"},
            {"parameter": "TURBIDITY", "value": 0.9, "unit": "NTU", "method": "DIRECT", "probe_label": "TURB-01"},
            {"parameter": "TEMPERATURE", "value": 28.7, "unit": "°C", "method": "DIRECT", "probe_label": "TEMP-01"},
        ],
    }
    body = json.dumps(test, ensure_ascii=False).encode("utf-8")
    ts, nonce = now.isoformat().replace("+00:00", "Z"), secrets.token_hex(16)
    headers = {"Content-Type": "application/json", "X-Device-Id": a.device, "X-Timestamp": ts, "X-Nonce": nonce,
               "X-Signature": sign(secret, "POST", PATH, ts, nonce, body)}
    r = httpx.post(API + PATH, content=body, headers=headers, timeout=20)
    print(r.status_code, json.dumps(r.json(), indent=2, ensure_ascii=False))
    if r.status_code in (200, 201):
        print(f"\nClaim code for the family: {claim_code}  (test {test['test_id']})")
    sys.exit(0 if r.status_code in (200, 201) else 1)


if __name__ == "__main__":
    main()
