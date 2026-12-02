"""Login and account shapes (API contract: Login and accounts)."""
from pydantic import BaseModel, ConfigDict, Field

from app.schemas.common import Role


class LoginRequest(BaseModel):
    username: str = Field(min_length=3, max_length=60)
    pin: str = Field(min_length=4, max_length=12)


class SignupRequest(BaseModel):
    invitation_code: str = Field(min_length=4, max_length=40)
    username: str = Field(min_length=3, max_length=60, pattern=r"^[a-z0-9._-]+$")
    pin: str = Field(min_length=6, max_length=6)


class RefreshRequest(BaseModel):
    refresh_token: str


class ChangePinRequest(BaseModel):
    current_pin: str
    new_pin: str = Field(min_length=6, max_length=6)


class UserOut(BaseModel):
    # from_attributes=True: this schema can be filled straight from a UserAccount entity
    model_config = ConfigDict(from_attributes=True)

    user_id: int
    username: str
    role: Role
    household_id: int | None = None


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    user: UserOut


class AccessTokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"


class CurrentUser(BaseModel):
    """Who is calling, taken from the access token (not from the request body)."""
    user_id: int
    role: Role
    household_id: int | None = None


class SiteOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    site_id: int
    name: str
    district: str | None = None


class MeOut(BaseModel):
    user_id: int
    username: str
    role: Role
    household_id: int | None = None
    sites: list[SiteOut]
