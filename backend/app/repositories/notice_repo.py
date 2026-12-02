"""Notices: messages to a family (new result, result updated, purifier alert)."""
from sqlalchemy import case, func, select

from app.core.clock import utc_now
from app.models import Notice
from app.repositories.base import Repository


class NoticeRepository(Repository):
    def add_for_test(self, household_id: int, test_id: str, event: str) -> Notice:
        notice = Notice(household_id=household_id, test_id=test_id, event=event)
        self.session.add(notice)
        self.session.flush()
        return notice

    def count_mine(self, household_id: int) -> int:
        query = select(func.count()).select_from(Notice).where(Notice.household_id == household_id)
        return self.session.scalar(query)

    def mine(self, household_id: int, offset: int, size: int) -> list[Notice]:
        """One page of a family's notices: unread first, then newest first."""
        unread_first = case((Notice.read_at.is_(None), 0), else_=1)
        query = (
            select(Notice)
            .where(Notice.household_id == household_id)
            .order_by(unread_first, Notice.created_at.desc())
            .offset(offset)
            .limit(size)
        )
        return list(self.session.scalars(query))

    def mark_read(self, household_id: int, notice_id: int) -> None:
        notice = self.session.get(Notice, notice_id)
        # only the family's own notice, and only once
        if notice is None or notice.household_id != household_id:
            return
        if notice.read_at is None:
            notice.read_at = utc_now()
