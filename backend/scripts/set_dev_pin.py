"""DEV ONLY: give a sample user a PIN you know, so you can log in on your own machine.

    python -m scripts.set_dev_pin family.nallur12 246810

The sample data has made-up PIN hashes, so nobody can log in until you run this.
Never run it against a real database.
"""
import sys

from app.core.config import get_settings
from app.core.security import hash_pin
from app.db.session import SessionLocal
from app.repositories.user_repo import UserRepository

if get_settings().app_env != "dev":
    sys.exit("Refusing: APP_ENV is not dev")

username = sys.argv[1]
pin = sys.argv[2]

# SessionLocal.begin() commits at the end of the "with" block (or rolls back on an error)
with SessionLocal.begin() as session:
    user = UserRepository(session).by_username(username)
    if user is None:
        print(f"No user called {username}")
    else:
        user.pin_hash = hash_pin(pin)
        user.failed_count = 0
        user.locked_until = None
        print("PIN set")
