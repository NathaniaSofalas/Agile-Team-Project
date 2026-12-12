"""Things an endpoint can ask for: the database session, the logged-in user, a role check, the raw body."""
from typing import Annotated

from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.core.security import read_token
from app.db.session import get_session
from app.schemas.auth import CurrentUser

# The database session for one request. Use it in an endpoint like this:
#     def my_tests(session: SessionDep): ...
# scope="function" makes FastAPI commit (or roll back) BEFORE the reply is sent,
# so a save that fails is never reported to the app as a success.
SessionDep = Annotated[Session, Depends(get_session, scope="function")]

bearer = HTTPBearer(auto_error=False)


def current_user(credentials: HTTPAuthorizationCredentials | None = Depends(bearer)) -> CurrentUser:
    """Read the login token from the Authorization header and return who is calling."""
    if credentials is None:
        raise AppError("UNAUTHENTICATED", "Not logged in.", 401)
    payload = read_token(credentials.credentials, kind="access")
    return CurrentUser(user_id=int(payload["sub"]), role=payload["role"], household_id=payload.get("hh"))


def require_role(*roles: str):
    """Only let these roles in. Use it like this:
        tech = require_role("TECHNICIAN", "ADMIN")
        def my_sites(user: CurrentUser = Depends(tech)): ...
    """
    def check_role(user: CurrentUser = Depends(current_user)) -> CurrentUser:
        if user.role not in roles:
            raise AppError("FORBIDDEN", "You do not have access to this.", 403)
        return user

    return check_role


async def raw_body(request: Request) -> bytes:
    """Device requests are signed over the exact bytes sent, so we keep them before reading the JSON."""
    return await request.body()


def not_built(what: str) -> AppError:
    """The error for an endpoint that is planned but not written yet."""
    return AppError("NOT_IMPLEMENTED", f"Not built yet: {what}. See the API contract and the build order.", 501)
