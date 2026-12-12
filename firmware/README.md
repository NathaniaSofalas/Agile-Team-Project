# Firmware (ESP32): Device 1 robot and Device 2 purifier monitor

Owned by the firmware team. The backend never reads this folder; the robot talks to it only through the Device API.

What the firmware must match on the backend side:

- **Signing every request** (API contract, Device API): HMAC-SHA256 over
  `METHOD \n path \n X-Timestamp \n X-Nonce \n sha256(body)` with the device's secret key.
  Headers: `X-Device-Id`, `X-Timestamp` (UTC, e.g. `2026-12-02T05:00:00Z`), `X-Nonce` (32 hex characters, new each time), `X-Signature`.
- **Clock:** within 5 minutes of real time (use NTP), or the request is refused.
- **Reference code:** `backend/scripts/fake_robot.py` signs and uploads a test exactly the way the robot must.
  `backend/app/services/assessment_engine.py` is the reference for judging a test on the robot.

Never commit device secret keys. Ask the backend group for a test key.
