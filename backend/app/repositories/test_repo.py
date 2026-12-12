"""Water tests (table dbo.test) and their robot readings (dbo.measurement)."""
from sqlalchemy import select

from app.models import Measurement, WaterTest
from app.repositories.base import Repository


class WaterTestRepository(Repository):
    def get(self, test_id: str) -> WaterTest | None:
        return self.session.get(WaterTest, test_id)

    def add(self, test: WaterTest) -> WaterTest:
        self.session.add(test)
        self.session.flush()
        return test

    def add_measurement(self, measurement: Measurement) -> Measurement:
        self.session.add(measurement)
        self.session.flush()    # sends the INSERT now, so measurement.measurement_id is filled in
        return measurement

    def readings(self, test_id: str) -> list[Measurement]:
        query = select(Measurement).where(Measurement.test_id == test_id).order_by(Measurement.measurement_id)
        return list(self.session.scalars(query))
