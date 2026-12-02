"""Login, sign-up with an invitation code, token refresh and PIN change."""
from datetime import timedelta

from sqlalchemy.orm import Session

from app.core import security
from app.core.clock import utc_now
from app.core.config import get_settings
from app.core.errors import AppError
from app.models import UserAccount
from app.repositories.audit_repo import AuditRepository
from app.repositories.user_repo import UserRepository

LOGIN_FAILED = AppError("LOGIN_FAILED", "Wrong username or PIN.", 401)

# A real hash of a fake PIN. When the username does not exist we still check a PIN against it,
# so a wrong username takes as long as a wrong PIN and nobody can guess usernames from the timing.
DUMMY_HASH = security.hash_pin("000000-not-a-real-pin")


class AuthService:
    def __init__(self, session: Session):
        self.users = UserRepository(session)
        self.audit = AuditRepository(session)

    def login(self, username: str, pin: str) -> dict | None:
        """Returns the tokens, or None when the username or PIN is wrong.

        Why None and not an error? Raising an error rolls back the whole request, and that would
        also undo the failed-login count we save below. So the router sends the LOGIN_FAILED reply.
        """
        settings = get_settings()
        user = self.users.by_username(username)
        if user is None:
            security.verify_pin(DUMMY_HASH, pin)
            return None

        now = utc_now()
        if user.locked_until is not None and user.locked_until > now:
            raise AppError("ACCOUNT_LOCKED", "Too many wrong PINs. Try again later.", 423)

        if not security.verify_pin(user.pin_hash, pin):
            # count the wrong PIN; lock the account after too many
            user.failed_count = user.failed_count + 1
            if user.failed_count >= settings.max_failed_logins:
                user.locked_until = now + timedelta(minutes=settings.lock_minutes)
            return None

        user.failed_count = 0
        user.locked_until = None
        self.audit.log(user.user_id, user.role, "LOGIN", "user_account", user.user_id)
        return make_tokens(user)

    def signup(self, code: str, username: str, pin: str) -> dict:
        security.check_new_pin(pin)
        household_id = self.users.use_invitation(security.code_hashes(code))
        if household_id is None:
            raise AppError("INVITE_INVALID", "This invitation code is not valid.", 400, "invitation_code")

        user = UserAccount(username=username, role="HOUSEHOLD", pin_hash=security.hash_pin(pin),
                           household_id=household_id)
        self.users.add(user)
        self.audit.log(user.user_id, "HOUSEHOLD", "SIGN_UP", "user_account", user.user_id,
                       details={"household_id": household_id})
        return make_tokens(user)

    def refresh(self, refresh_token: str) -> str:
        payload = security.read_token(refresh_token, kind="refresh")
        user = self.users.by_id(int(payload["sub"]))
        if user is None:
            raise AppError("UNAUTHENTICATED", "Not logged in.", 401)
        if user.locked_until is not None and user.locked_until > utc_now():
            raise AppError("ACCOUNT_LOCKED", "Account is locked.", 423)
        return security.make_token(user.user_id, user.role, user.household_id)

    def profile(self, user_id: int) -> dict:
        """The logged-in user, and (for a technician) the sites they work at."""
        user = self.users.by_id(user_id)
        if user is None:
            raise AppError("UNAUTHENTICATED", "Not logged in.", 401)
        sites = []
        if user.role == "TECHNICIAN":
            sites = self.users.sites_of(user_id)
        return {"user_id": user.user_id, "username": user.username, "role": user.role,
                "household_id": user.household_id, "sites": sites}

    def change_pin(self, user_id: int, current_pin: str, new_pin: str) -> None:
        user = self.users.by_id(user_id)
        if user is None or not security.verify_pin(user.pin_hash, current_pin):
            raise LOGIN_FAILED
        security.check_new_pin(new_pin)
        user.pin_hash = security.hash_pin(new_pin)
        self.audit.log(user_id, user.role, "CHANGE_PIN", "user_account", user_id)


def make_tokens(user: UserAccount) -> dict:
    """The reply after a successful login or sign-up."""
    access_token = security.make_token(user.user_id, user.role, user.household_id)
    refresh_token = security.make_token(user.user_id, user.role, user.household_id, kind="refresh")
    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "user": {"user_id": user.user_id, "username": user.username, "role": user.role,
                 "household_id": user.household_id},
    }
