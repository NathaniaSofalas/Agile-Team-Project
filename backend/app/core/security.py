"""PIN hashing (Argon2id), login tokens (JWT) and code hashing (SHA-256)."""
import hashlib
import hmac
import secrets
from datetime import UTC, datetime, timedelta

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError

from app.core.config import get_settings
from app.core.errors import AppError

hasher = PasswordHasher()  # Argon2id with safe defaults


# ---- PINs ---------------------------------------------------------------------------------
def hash_pin(pin: str) -> str:
    """Turn a PIN into a hash to store. The PIN itself is never stored."""
    return hasher.hash(pin)


def verify_pin(pin_hash: str, pin: str) -> bool:
    """True if the PIN matches the stored hash."""
    try:
        return hasher.verify(pin_hash, pin)
    except (VerificationError, InvalidHashError):
        return False


def check_new_pin(pin: str) -> None:
    """A new PIN must be 6 digits, and not all the same digit (like 111111)."""
    problem = AppError("VALIDATION_FAILED", "PIN must be 6 digits and not all the same digit.", 422, "pin")
    if len(pin) != 6 or not pin.isdigit():
        raise problem
    if pin == pin[0] * 6:
        raise problem


# ---- invitation and claim codes ------------------------------------------------------------
def sha256_hex(text: str) -> str:
    """The database stores only SHA-256 of codes (CHAR(64)), never the code itself."""
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def code_hashes(code: str) -> tuple[str, str]:
    """Hashes to look a typed code up by: exactly as typed (trimmed), and in capitals,
    so 'k7p-...' and 'K7P-...' both work. New codes are always made in capitals."""
    typed = code.strip()
    return sha256_hex(typed), sha256_hex(typed.upper())


def new_human_code() -> str:
    """Short code a person can type, e.g. 7K4-PQ9-XM2 (no 0/O/1/I to avoid mistakes)."""
    alphabet = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
    raw = ""
    for _ in range(9):
        raw = raw + secrets.choice(alphabet)    # secrets, not random: codes must be unguessable
    return f"{raw[:3]}-{raw[3:6]}-{raw[6:]}"


# ---- tokens --------------------------------------------------------------------------------
def make_token(user_id: int, role: str, household_id: int | None, kind: str = "access") -> str:
    """Make a signed login token. kind="access" lasts 15 minutes, kind="refresh" lasts 7 days."""
    settings = get_settings()
    now = datetime.now(UTC)
    if kind == "access":
        lifetime = timedelta(minutes=settings.access_token_minutes)
    else:
        lifetime = timedelta(days=settings.refresh_token_days)
    expires = now + lifetime

    payload = {
        "sub": str(user_id),      # who
        "role": role,
        "hh": household_id,       # the family, for HOUSEHOLD users
        "typ": kind,
        "iat": int(now.timestamp()),       # issued at
        "exp": int(expires.timestamp()),   # expires at
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)


def read_token(token: str, kind: str = "access") -> dict:
    """Check a token's signature and expiry, and return what is inside it."""
    settings = get_settings()
    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
    except jwt.ExpiredSignatureError:
        raise AppError("UNAUTHENTICATED", "Login has expired. Please log in again.", 401) from None
    except jwt.PyJWTError:
        raise AppError("UNAUTHENTICATED", "Not logged in.", 401) from None
    if payload.get("typ") != kind:
        raise AppError("UNAUTHENTICATED", "Wrong kind of token.", 401)
    return payload


# ---- device request signing ----------------------------------------------------------------
def device_string_to_sign(method: str, path: str, timestamp: str, nonce: str, body: bytes) -> bytes:
    """Exactly what the ESP32 signs (API contract, Device API):
    METHOD \\n path \\n X-Timestamp \\n X-Nonce \\n sha256(body) hex"""
    body_hash = hashlib.sha256(body).hexdigest()
    lines = [method.upper(), path, timestamp, nonce, body_hash]
    return "\n".join(lines).encode("utf-8")


def device_signature(secret_hex: str, method: str, path: str, timestamp: str, nonce: str, body: bytes) -> str:
    """HMAC-SHA256 of the string to sign, with the device's secret key. The robot does the same."""
    message = device_string_to_sign(method, path, timestamp, nonce, body)
    secret = bytes.fromhex(secret_hex)
    return hmac.new(secret, message, hashlib.sha256).hexdigest()


def signatures_match(expected: str, received: str) -> bool:
    """Compare two signatures. compare_digest takes the same time whatever the answer,
    so an attacker cannot learn the signature one character at a time."""
    return hmac.compare_digest(expected.lower(), received.lower())
