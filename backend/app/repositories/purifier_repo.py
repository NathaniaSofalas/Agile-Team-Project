"""Purifier installations and their readings (Device 2)."""
from datetime import datetime

from sqlalchemy import select, text

from app.models import PurifierInstallation, PurifierReading
from app.repositories.base import Repository


class PurifierRepository(Repository):
    def active_installation(self, device_id: str) -> PurifierInstallation | None:
        """The purifier this monitor is fitted to right now (at most one)."""
        query = select(PurifierInstallation).where(
            PurifierInstallation.device_id == device_id,
            PurifierInstallation.uninstalled_at.is_(None),
        )
        return self.session.scalars(query).first()

    def reading_exists(self, installation_id: int, device_event_id: str, metric_code: str) -> bool:
        query = select(PurifierReading.reading_id).where(
            PurifierReading.installation_id == installation_id,
            PurifierReading.device_event_id == device_event_id,
            PurifierReading.metric_code == metric_code,
        )
        return self.session.scalar(query) is not None

    def add_reading(self, installation_id: int, device_event_id: str, metric, device_time: datetime) -> PurifierReading:
        reading = PurifierReading(
            installation_id=installation_id,
            device_event_id=device_event_id,
            metric_code=metric.metric_code,
            numeric_value=metric.numeric_value,
            state_value=metric.state_value,
            unit=metric.unit,
            valid=metric.valid,
            device_time=device_time,
        )
        self.session.add(reading)
        self.session.flush()
        return reading

    def household_purifiers(self, household_id: int) -> list[dict]:
        """A family's purifiers, each with its latest reading and number of open alerts.
        This report uses two sub-queries, so it is clearer written as SQL."""
        sql = text("""
            SELECT pi.installation_id, pi.purifier_label, pi.status, pi.installed_at,
                   (SELECT TOP (1) CONCAT(pr.metric_code, ' = ',
                                          COALESCE(pr.state_value, CAST(pr.numeric_value AS VARCHAR(20))))
                      FROM dbo.purifier_reading pr
                     WHERE pr.installation_id = pi.installation_id
                     ORDER BY pr.device_time DESC, pr.reading_id DESC) AS latest_reading,
                   (SELECT COUNT(*) FROM dbo.purifier_alert pa
                     WHERE pa.installation_id = pi.installation_id AND pa.status <> 'RESOLVED') AS open_alerts
            FROM dbo.purifier_installation pi
            WHERE pi.household_id = :household_id
            ORDER BY pi.installed_at DESC
        """)
        result = self.session.execute(sql, {"household_id": household_id})
        rows = []
        for row in result.mappings():
            rows.append(dict(row))
        return rows
