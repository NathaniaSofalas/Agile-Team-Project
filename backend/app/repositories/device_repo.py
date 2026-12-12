"""Devices, their probes, calibrations, nonces and rule packages."""
from datetime import datetime

from sqlalchemy import select

from app.core.clock import utc_now
from app.models import Calibration, Device, DeviceNonce, DevicePackage, RulePackage, SensorProbe
from app.repositories.base import Repository


class DeviceRepository(Repository):
    def get(self, device_id: str) -> Device | None:
        return self.session.get(Device, device_id)

    def use_nonce(self, device_id: str, nonce: str) -> None:
        """Save the nonce. If the same request is sent again, the primary key is broken,
        SQL Server refuses the row, and the API answers DEVICE_REPLAY (409)."""
        self.session.add(DeviceNonce(device_id=device_id, nonce=nonce))
        self.session.flush()

    def probes_by_label(self, device_id: str) -> dict[str, int]:
        """{"PH-01": 1, "EC-01": 2, ...}: probe label -> probe_id, for one device."""
        query = select(SensorProbe).where(SensorProbe.device_id == device_id)
        probes = {}
        for probe in self.session.scalars(query):
            probes[probe.probe_label] = probe.probe_id
        return probes

    def add_calibration(self, calibration: Calibration) -> Calibration:
        self.session.add(calibration)
        self.session.flush()
        return calibration

    def newest_package(self) -> RulePackage | None:
        """The newest package that is not revoked and not expired."""
        query = (
            select(RulePackage)
            .where(RulePackage.revoked == False)  # noqa: E712  (SQLAlchemy needs == here, not "is")
            .where(RulePackage.expires_at > utc_now())
            .order_by(RulePackage.package_id.desc())
        )
        return self.session.scalars(query).first()

    def mark_package_installed(self, device_id: str, package_id: int, installed_at: datetime) -> None:
        """Remember that a device installed a package. Doing it twice changes nothing."""
        existing = self.session.get(DevicePackage, (device_id, package_id))
        if existing is None:
            self.session.add(DevicePackage(device_id=device_id, package_id=package_id, installed_at=installed_at))
