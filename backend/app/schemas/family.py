"""What the family app shows (API contract: Family endpoints)."""
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.common import ResultState


class MyTestItem(BaseModel):
    test_id: str
    tested_at: datetime
    site: str | None
    source_type: str
    source_label: str | None
    result_state: ResultState | None
    linked_by: str


class ReadingView(BaseModel):
    parameter: str
    value: float | None
    unit: str
    how: str
    limit: str | None
    verdict: str


class FindingView(BaseModel):
    code: str
    evidence: str
    message: str | None
    source: str | None


class TestDetail(BaseModel):
    test_id: str
    tested_at: datetime
    source_type: str
    result_state: ResultState | None
    judged_by: str | None
    readings: list[ReadingView]
    findings: list[FindingView]
    limitation: str | None


class ClaimRequest(BaseModel):
    test_id: str = Field(max_length=40)
    claim_code: str = Field(min_length=4, max_length=60)


class MyTestsPage(BaseModel):
    """One page of the family's tests."""
    items: list[MyTestItem]
    page: int
    size: int
    total: int


class NoticeOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    notice_id: int
    event: str
    test_id: str | None
    purifier_alert_id: int | None
    created_at: datetime
    read_at: datetime | None


class NoticesPage(BaseModel):
    """One page of the family's notices."""
    items: list[NoticeOut]
    page: int
    size: int
    total: int


class PurifierOut(BaseModel):
    installation_id: int
    purifier_label: str
    status: str
    installed_at: datetime
    latest_reading: str | None
    open_alerts: int
