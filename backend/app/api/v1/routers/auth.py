"""Login and accounts."""
from fastapi import APIRouter, status

from app.api.deps import SessionDep
from app.core.errors import error_response
from app.schemas.auth import AccessTokenResponse, LoginRequest, RefreshRequest, SignupRequest, TokenResponse
from app.services.auth_service import LOGIN_FAILED, AuthService

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post("/login", response_model=TokenResponse)
def login(body: LoginRequest, session: SessionDep):
    tokens = AuthService(session).login(body.username, body.pin)
    if tokens is None:
        # return (not raise) the error, so the failed-login count is still saved
        return error_response(LOGIN_FAILED)
    return tokens


@router.post("/signup", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
def signup(body: SignupRequest, session: SessionDep):
    """A family member creates an account with the invitation code from the technician."""
    return AuthService(session).signup(body.invitation_code, body.username, body.pin)


@router.post("/refresh", response_model=AccessTokenResponse)
def refresh(body: RefreshRequest, session: SessionDep):
    access_token = AuthService(session).refresh(body.refresh_token)
    return {"access_token": access_token}


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
def logout():
    """Tokens are not stored on the server yet, so the app just forgets them.
    To cancel refresh tokens on the server we would need a new table (refresh_token) in a migration."""
    return None
