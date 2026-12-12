"""Household shapes (API contract: Technician endpoints)."""
from pydantic import BaseModel, ConfigDict, Field


class HouseholdIn(BaseModel):
    """What a technician sends to register a family."""
    label: str = Field(min_length=3, max_length=80)          # e.g. "Nallur house 14"
    contact_phone: str | None = Field(default=None, pattern=r"^\+?[0-9]{9,15}$")


class HouseholdOut(BaseModel):
    """What the API sends back. Built straight from a Household entity."""
    model_config = ConfigDict(from_attributes=True)

    household_id: int
    label: str


class InvitationRequest(BaseModel):
    household_id: int
