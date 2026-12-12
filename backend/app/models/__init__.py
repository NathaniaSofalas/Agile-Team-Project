"""All 46 entity models: one file per table.

Importing them here lets Alembic and SQLAlchemy see every table.
sysdiagrams (made by SSMS for diagrams) has no model on purpose.
"""
from app.models.assessment import Assessment
from app.models.assessment_input import AssessmentInput
from app.models.audit_event import AuditEvent
from app.models.calibration import Calibration
from app.models.delivery import Delivery
from app.models.device import Device
from app.models.device_nonce import DeviceNonce
from app.models.device_package import DevicePackage
from app.models.finding import Finding
from app.models.health_guidance import HealthGuidance
from app.models.household import Household
from app.models.household_test import HouseholdTest
from app.models.invitation import Invitation
from app.models.lab_result import LabResult
from app.models.lab_sample import LabSample
from app.models.measurement import Measurement
from app.models.message_set import MessageSet
from app.models.message_template import MessageTemplate
from app.models.notice import Notice
from app.models.outbox_event import OutboxEvent
from app.models.parameter_definition import ParameterDefinition
from app.models.probe_capability import ProbeCapability
from app.models.purifier_alert import PurifierAlert
from app.models.purifier_installation import PurifierInstallation
from app.models.purifier_reading import PurifierReading
from app.models.recommendation_rule import RecommendationRule
from app.models.recommendation_rule_test import RecommendationRuleTest
from app.models.required_test import RequiredTest
from app.models.rule_limit import RuleLimit
from app.models.rule_package import RulePackage
from app.models.rule_set import RuleSet
from app.models.sensor_probe import SensorProbe
from app.models.site import Site
from app.models.source_reference import SourceReference
from app.models.technician_site import TechnicianSite
from app.models.test import WaterTest
from app.models.treatment_answer import TreatmentAnswer
from app.models.treatment_capability import TreatmentCapability
from app.models.treatment_item_finding import TreatmentItemFinding
from app.models.treatment_item_test import TreatmentItemTest
from app.models.treatment_question import TreatmentQuestion
from app.models.treatment_recommendation import TreatmentRecommendation
from app.models.treatment_set import TreatmentSet
from app.models.treatment_technology import TreatmentTechnology
from app.models.user_account import UserAccount
from app.models.water_source import WaterSource

__all__ = [
    "Assessment",
    "AssessmentInput",
    "AuditEvent",
    "Calibration",
    "Delivery",
    "Device",
    "DeviceNonce",
    "DevicePackage",
    "Finding",
    "HealthGuidance",
    "Household",
    "HouseholdTest",
    "Invitation",
    "LabResult",
    "LabSample",
    "Measurement",
    "MessageSet",
    "MessageTemplate",
    "Notice",
    "OutboxEvent",
    "ParameterDefinition",
    "ProbeCapability",
    "PurifierAlert",
    "PurifierInstallation",
    "PurifierReading",
    "RecommendationRule",
    "RecommendationRuleTest",
    "RequiredTest",
    "RuleLimit",
    "RulePackage",
    "RuleSet",
    "SensorProbe",
    "Site",
    "SourceReference",
    "TechnicianSite",
    "WaterTest",
    "TreatmentAnswer",
    "TreatmentCapability",
    "TreatmentItemFinding",
    "TreatmentItemTest",
    "TreatmentQuestion",
    "TreatmentRecommendation",
    "TreatmentSet",
    "TreatmentTechnology",
    "UserAccount",
    "WaterSource",
]
