"""Technician work: families, invitations, and (later) links, devices and lab samples."""
from datetime import timedelta

from sqlalchemy.orm import Session

from app.core import security
from app.core.clock import utc_now
from app.core.errors import not_found
from app.models import Household, Site
from app.repositories.audit_repo import AuditRepository
from app.repositories.household_repo import HouseholdRepository
from app.repositories.user_repo import UserRepository
from app.schemas.auth import CurrentUser
from app.schemas.household import HouseholdIn


class TechService:
    def __init__(self, session: Session):
        self.households = HouseholdRepository(session)
        self.users = UserRepository(session)
        self.audit = AuditRepository(session)

    def my_sites(self, user: CurrentUser) -> list[Site]:
        return self.users.sites_of(user.user_id)

    def add_household(self, user: CurrentUser, data: HouseholdIn) -> Household:
        """Register a family."""
        household = self.households.add(data.label.strip(), data.contact_phone)
        self.audit.log(user.user_id, user.role, "ADD_HOUSEHOLD", "household", household.household_id)
        return household

    def create_invitation(self, user: CurrentUser, household_id: int) -> dict:
        """Make a sign-up code for a family. The code is shown ONCE; only its SHA-256 hash is stored."""
        if self.households.get(household_id) is None:
            raise not_found("Household not found.")

        code = security.new_human_code()
        expires_at = utc_now() + timedelta(days=7)
        invitation = self.users.add_invitation(household_id, security.sha256_hex(code), expires_at, user.user_id)
        self.audit.log(user.user_id, user.role, "ISSUE_INVITATION", "invitation", invitation.invitation_id,
                       details={"household_id": household_id})
        return {"invitation_id": invitation.invitation_id, "code": code, "expires_at": expires_at.isoformat() + "Z"}
