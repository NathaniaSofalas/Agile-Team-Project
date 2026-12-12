import pytest

from app.core import security
from app.core.errors import AppError


def test_pin_hash_and_verify():
    h = security.hash_pin("246810")
    assert h.startswith("$argon2id$")
    assert security.verify_pin(h, "246810") and not security.verify_pin(h, "246811")


@pytest.mark.parametrize("pin", ["12345", "1234567", "abcdef", "111111"])
def test_weak_pins_refused(pin):
    with pytest.raises(AppError):
        security.check_new_pin(pin)


def test_tokens_round_trip_and_kind():
    t = security.make_token(6, "HOUSEHOLD", 1)
    assert security.read_token(t)["hh"] == 1
    with pytest.raises(AppError):
        security.read_token(t, kind="refresh")


def test_code_hashes_accept_typed_and_capitals():
    stored = security.sha256_hex("INV-5")
    assert stored in security.code_hashes(" inv-5 ")
    assert security.sha256_hex("claim-WT-1008") in security.code_hashes("claim-WT-1008")


def test_human_codes_are_readable():
    code = security.new_human_code()
    assert len(code) == 11 and code.count("-") == 2 and not set("01IO") & set(code)


def test_device_signature_changes_with_any_byte():
    secret = "ab" * 32
    a = security.device_signature(secret, "POST", "/api/v1/device/tests", "2026-11-30T10:00:00Z", "0" * 32, b'{"x":1}')
    b = security.device_signature(secret, "POST", "/api/v1/device/tests", "2026-11-30T10:00:00Z", "0" * 32, b'{"x":2}')
    assert a != b and security.signatures_match(a, a.upper())
