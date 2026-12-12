"""Users, their invitations and the technician's sites."""
from datetime import datetime

from sqlalchemy import select, text

from app.models import Invitation, Site, TechnicianSite, UserAccount
from app.repositories.base import Repository


class UserRepository(Repository):
    def by_username(self, username: str) -> UserAccount | None:
        query = select(UserAccount).where(UserAccount.username == username)
        return self.session.scalars(query).first()

    def by_id(self, user_id: int) -> UserAccount | None:
        # session.get finds a row by its primary key
        return self.session.get(UserAccount, user_id)

    def add(self, user: UserAccount) -> UserAccount:
        self.session.add(user)
        self.session.flush()    # sends the INSERT now, so user.user_id is filled in
        return user

    def sites_of(self, user_id: int) -> list[Site]:
        """The sites a technician works at."""
        query = (
            select(Site)
            .join(TechnicianSite, TechnicianSite.site_id == Site.site_id)
            .where(TechnicianSite.user_id == user_id)
            .order_by(Site.name)
        )
        return list(self.session.scalars(query))

    def add_invitation(self, household_id: int, code_hash: str, expires_at: datetime, issued_by: int) -> Invitation:
        invitation = Invitation(household_id=household_id, code_verifier=code_hash,
                                expires_at=expires_at, issued_by=issued_by)
        self.session.add(invitation)
        self.session.flush()
        return invitation

    def use_invitation(self, code_hashes: tuple[str, str]) -> int | None:
        """Mark an unused, unexpired invitation as used and return its household_id (None if no match).

        This is written as one SQL statement on purpose: if two phones send the same code at the
        same moment, only one of them can win. (invitation has no triggers, so OUTPUT is allowed.)
        """
        sql = text(
            "UPDATE dbo.invitation SET used_at = SYSUTCDATETIME() "
            "OUTPUT INSERTED.household_id "
            "WHERE code_verifier IN (:hash1, :hash2) AND used_at IS NULL AND expires_at > SYSUTCDATETIME()"
        )
        result = self.session.execute(sql, {"hash1": code_hashes[0], "hash2": code_hashes[1]})
        return result.scalar()

