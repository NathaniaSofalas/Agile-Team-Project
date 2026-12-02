:ON ERROR EXIT
-- FLOH2O | SQL Server 2019+ | Run using SSMS or sqlcmd (GO batches).
-- Use a new database for V001. Back up before V002/V003.
-- Recommended: sqlcmd -b (stop on first error). In SSMS, use SQLCMD Mode with :ON ERROR EXIT.
-- Do not continue executing later batches after an error.
-- VARCHAR uses UTF-8 collation; JSON uses NVARCHAR(MAX) with ISJSON checks.
-- Signed BIGINT replaces unsigned BIGINT (nonnegative checks; reduced maximum).
USE [smart_water];
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;
GO
IF OBJECT_ID(N'dbo.measurement', N'U') IS NULL OR OBJECT_ID(N'dbo.parameter_definition', N'U') IS NOT NULL THROW 51000, 'V003 requires V001 and V002, and must not already be applied', 1;
GO
BEGIN TRANSACTION;
GO
CREATE TABLE dbo.parameter_definition (
    [parameter_code] VARCHAR(24)  NOT NULL,
    [display_name] VARCHAR(80)  NOT NULL,
    [canonical_unit] VARCHAR(32)  NULL,
    [screening_role] VARCHAR(16)  NOT NULL,
    [device_target] BIT      NOT NULL DEFAULT 0,
    [active] BIT      NOT NULL DEFAULT 1,
    PRIMARY KEY (parameter_code),
    CONSTRAINT ck_param_code CHECK (parameter_code COLLATE Latin1_General_100_BIN2 LIKE '[A-Z]%' AND parameter_code COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^A-Z0-9_]%' AND DATALENGTH(parameter_code) = DATALENGTH(RTRIM(parameter_code))),
    CONSTRAINT ck_param_role CHECK (screening_role IN ('MAIN','SUPPORT','LAB_ONLY'))
);

GO
INSERT INTO dbo.parameter_definition (parameter_code, display_name, canonical_unit, screening_role, device_target) VALUES
  ('PH',          'pH',                         'pH',            'MAIN',     1),
  ('TURBIDITY',   'Turbidity',                  'NTU',           'MAIN',     1),
  ('EC',          'Electrical conductivity',    N'µS/cm',         'MAIN',     1),
  ('TDS',         'Total dissolved solids',     'mg/L',          'MAIN',     1),
  ('COLOUR',      'Colour',                     NULL,            'MAIN',     1),
  ('HARDNESS',    'Total hardness',             'mg/L as CaCO3', 'MAIN',     1),
  ('TEMPERATURE', 'Water temperature',          N'°C',            'SUPPORT',  1),
  ('E_COLI',      'E. coli',                    NULL,            'LAB_ONLY', 0),
  ('IRON',        'Iron',                       'mg/L',          'LAB_ONLY', 0),
  ('MANGANESE',   'Manganese',                  'mg/L',          'LAB_ONLY', 0),
  ('CHLORIDE',    'Chloride',                   'mg/L',          'LAB_ONLY', 0);
GO
ALTER TABLE dbo.rule_limit DROP CONSTRAINT ck_enum_rule_limit_parameter;
GO
ALTER TABLE dbo.rule_limit ALTER COLUMN unit      VARCHAR(32) NOT NULL;
GO
ALTER TABLE dbo.rule_limit ADD CONSTRAINT fk_rulelimit_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code);
GO
ALTER TABLE dbo.required_test DROP CONSTRAINT ck_enum_required_test_parameter;
GO
ALTER TABLE dbo.required_test ADD CONSTRAINT fk_requiredtest_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code);
GO
ALTER TABLE dbo.lab_result DROP CONSTRAINT ck_enum_lab_result_parameter;
GO
ALTER TABLE dbo.lab_result ALTER COLUMN unit      VARCHAR(32) NOT NULL;
GO
ALTER TABLE dbo.lab_result ADD CONSTRAINT fk_labresult_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code);
GO
ALTER TABLE dbo.finding DROP CONSTRAINT ck_enum_finding_parameter;
GO
ALTER TABLE dbo.finding ADD CONSTRAINT fk_finding_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code);
GO
ALTER TABLE dbo.treatment_capability DROP CONSTRAINT ck_enum_treatment_capability_parameter;
GO
ALTER TABLE dbo.treatment_capability ADD CONSTRAINT fk_capability_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code);
GO
ALTER TABLE dbo.recommendation_rule_test DROP CONSTRAINT ck_enum_recommendation_rule_test_parameter;
GO
ALTER TABLE dbo.recommendation_rule_test ADD CONSTRAINT fk_ruletest_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code);
GO
ALTER TABLE dbo.treatment_item_test DROP CONSTRAINT ck_enum_treatment_item_test_parameter;
GO
ALTER TABLE dbo.treatment_item_test ADD CONSTRAINT fk_itemtest_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code);
GO
ALTER TABLE dbo.calibration DROP CONSTRAINT ck_enum_calibration_parameter;
GO
ALTER TABLE dbo.calibration ADD CONSTRAINT fk_calibration_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code);
GO
ALTER TABLE dbo.measurement DROP CONSTRAINT ck_enum_measurement_parameter;
GO
ALTER TABLE dbo.measurement ALTER COLUMN unit      VARCHAR(32) NOT NULL;
GO
ALTER TABLE dbo.measurement ADD CONSTRAINT fk_measurement_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code);
GO
ALTER TABLE dbo.device ADD device_type VARCHAR(64) NOT NULL DEFAULT 'WATER_TESTER';
GO
ALTER TABLE dbo.device ADD CONSTRAINT ck_enum_device_device_type CHECK ([device_type] IN ('WATER_TESTER','PURIFIER_MONITOR'));
GO
ALTER TABLE dbo.device DROP CONSTRAINT fk_device_site;
GO
ALTER TABLE dbo.device DROP CONSTRAINT ck_unsigned_device_site_id;
GO
ALTER TABLE dbo.device ALTER COLUMN site_id BIGINT NULL;
GO
ALTER TABLE dbo.device ADD CONSTRAINT ck_unsigned_device_site_id CHECK (site_id >= 0);
GO
ALTER TABLE dbo.device ADD CONSTRAINT fk_device_site FOREIGN KEY (site_id) REFERENCES dbo.site (site_id);
GO
ALTER TABLE dbo.device ADD CONSTRAINT ck_device_site CHECK (device_type = 'PURIFIER_MONITOR' OR site_id IS NOT NULL);
GO
CREATE TABLE dbo.water_source (
    [water_source_id] BIGINT IDENTITY(1,1) NOT NULL,
    [site_id] BIGINT NULL,
    [household_id] BIGINT NULL,
    [label] VARCHAR(80)     NOT NULL,
    [source_type] VARCHAR(64) NOT NULL,
    [latitude] DECIMAL(9,6)    NULL,
    [longitude] DECIMAL(9,6)    NULL,
    [active] BIT         NOT NULL DEFAULT 1,
    CONSTRAINT ck_unsigned_water_source_water_source_id CHECK ([water_source_id] >= 0),
    CONSTRAINT ck_unsigned_water_source_site_id CHECK ([site_id] >= 0),
    CONSTRAINT ck_unsigned_water_source_household_id CHECK ([household_id] >= 0),
    CONSTRAINT ck_enum_water_source_source_type CHECK ([source_type] IN ('WELL','TAP')),
    PRIMARY KEY (water_source_id),
    CONSTRAINT fk_source_site      FOREIGN KEY (site_id)      REFERENCES dbo.site (site_id),
    CONSTRAINT fk_source_household FOREIGN KEY (household_id) REFERENCES dbo.household (household_id),
    CONSTRAINT ck_source_coords CHECK ((CASE WHEN latitude IS NULL THEN 1 ELSE 0 END) = (CASE WHEN longitude IS NULL THEN 1 ELSE 0 END)
                                     AND (latitude IS NULL OR latitude BETWEEN -90 AND 90)
                                     AND (longitude IS NULL OR longitude BETWEEN -180 AND 180))
);

GO
CREATE TABLE dbo.sensor_probe (
    [probe_id] BIGINT IDENTITY(1,1) NOT NULL,
    [device_id] VARCHAR(20)     NOT NULL,
    [probe_label] VARCHAR(40)     NOT NULL,
    [probe_kind] VARCHAR(40)     NULL,
    [model] VARCHAR(100)    NULL,
    [serial_number] VARCHAR(80)     NULL,
    [status] VARCHAR(20)     NOT NULL DEFAULT 'PLANNED',
    [installed_at] DATETIME2(6)     NULL,
    [removed_at] DATETIME2(6)     NULL,
    CONSTRAINT ck_unsigned_sensor_probe_probe_id CHECK ([probe_id] >= 0),
    PRIMARY KEY (probe_id),
    CONSTRAINT uk_probe_label UNIQUE (device_id, probe_label),
    CONSTRAINT fk_probe_device FOREIGN KEY (device_id) REFERENCES dbo.device (device_id),
    CONSTRAINT ck_probe_status CHECK (status IN ('PLANNED','INSTALLED','REMOVED')),
    CONSTRAINT ck_probe_dates  CHECK ((status <> 'INSTALLED' OR installed_at IS NOT NULL)
                                    AND (status <> 'REMOVED' OR removed_at IS NOT NULL))
);
CREATE UNIQUE INDEX uk_probe_serial ON dbo.sensor_probe (serial_number) WHERE serial_number IS NOT NULL;
GO
CREATE TABLE dbo.probe_capability (
    [probe_id] BIGINT NOT NULL,
    [parameter] VARCHAR(24)     NOT NULL,
    [output_mode] VARCHAR(24)     NOT NULL,
    CONSTRAINT ck_unsigned_probe_capability_probe_id CHECK ([probe_id] >= 0),
    PRIMARY KEY (probe_id, parameter),
    CONSTRAINT fk_probecap_probe FOREIGN KEY (probe_id)  REFERENCES dbo.sensor_probe (probe_id),
    CONSTRAINT fk_probecap_param FOREIGN KEY (parameter) REFERENCES dbo.parameter_definition (parameter_code),
    CONSTRAINT ck_probecap_mode  CHECK (output_mode IN ('DIRECT','DERIVED'))
);

GO
ALTER TABLE dbo.calibration ADD probe_id BIGINT NULL;
GO
ALTER TABLE dbo.calibration ADD CONSTRAINT fk_calibration_probe FOREIGN KEY (probe_id) REFERENCES dbo.sensor_probe (probe_id);
GO
ALTER TABLE dbo.measurement ADD measurement_method VARCHAR(24) NOT NULL DEFAULT 'DIRECT';
GO
ALTER TABLE dbo.measurement ADD probe_id BIGINT NULL;
GO
ALTER TABLE dbo.measurement ADD calibration_id BIGINT NULL;
GO
ALTER TABLE dbo.measurement ADD derived_from_measurement_id BIGINT NULL;
GO
ALTER TABLE dbo.measurement ADD derivation_version VARCHAR(30) NULL;
GO
ALTER TABLE dbo.measurement ADD CONSTRAINT uk_measurement_test UNIQUE (measurement_id, test_id);
GO
ALTER TABLE dbo.measurement ADD CONSTRAINT fk_measurement_probe       FOREIGN KEY (probe_id)       REFERENCES dbo.sensor_probe (probe_id);
GO
ALTER TABLE dbo.measurement ADD CONSTRAINT fk_measurement_calibration FOREIGN KEY (calibration_id) REFERENCES dbo.calibration (calibration_id);
GO
ALTER TABLE dbo.measurement ADD CONSTRAINT fk_measurement_derived FOREIGN KEY (derived_from_measurement_id, test_id)
                                        REFERENCES dbo.measurement (measurement_id, test_id);
GO
DROP TRIGGER IF EXISTS dbo.trg_measurement_bu;
GO
-- Source V003 assumes historical COLOUR readings are colorimetric.
UPDATE dbo.measurement SET measurement_method = 'COLORIMETRIC' WHERE parameter = 'COLOUR';
GO
-- Source V003 assumes historical TDS with EC in the same test is derived.
-- Verify these assumptions before running on populated data.
UPDATE tds SET measurement_method='DERIVED', derived_from_measurement_id=ec.measurement_id, derivation_version='LEGACY-UNRECORDED' FROM dbo.measurement tds JOIN dbo.measurement ec ON ec.test_id=tds.test_id AND ec.parameter='EC' WHERE tds.parameter='TDS';
GO
-- Source V003 selects the latest matching in-force calibration; no match remains NULL.
UPDATE m SET calibration_id=(SELECT TOP (1) c.calibration_id FROM dbo.calibration c WHERE c.device_id=t.device_id AND c.parameter=m.parameter AND c.done_at<=t.device_time AND t.device_time<c.due_at ORDER BY c.done_at DESC,c.calibration_id DESC) FROM dbo.measurement m JOIN dbo.test t ON t.test_id=m.test_id;
GO
ALTER TABLE dbo.measurement ADD CONSTRAINT ck_measurement_method CHECK (measurement_method IN ('DIRECT','DERIVED','COLORIMETRIC','OTHER'));
GO
ALTER TABLE dbo.measurement ADD CONSTRAINT ck_measurement_derived CHECK (
    (measurement_method = 'DERIVED' AND derived_from_measurement_id IS NOT NULL AND derivation_version IS NOT NULL) OR
    (measurement_method <> 'DERIVED' AND derived_from_measurement_id IS NULL AND derivation_version IS NULL));
GO
DROP TRIGGER IF EXISTS dbo.trg_test_bu;
GO
ALTER TABLE dbo.test ADD water_source_id BIGINT NULL;
GO
ALTER TABLE dbo.test ADD CONSTRAINT fk_test_source FOREIGN KEY (water_source_id) REFERENCES dbo.water_source (water_source_id);
GO
ALTER TABLE dbo.test DROP CONSTRAINT fk_test_calibration;
GO
ALTER TABLE dbo.test DROP CONSTRAINT ck_unsigned_test_calibration_id;
GO
ALTER TABLE dbo.test DROP COLUMN calibration_id;
GO
CREATE TABLE dbo.purifier_installation (
    [installation_id] BIGINT IDENTITY(1,1) NOT NULL,
    [device_id] VARCHAR(20)     NOT NULL,
    [household_id] BIGINT NOT NULL,
    [purifier_label] VARCHAR(80)     NOT NULL,
    [purifier_model] VARCHAR(100)    NULL,
    [installed_at] DATETIME2(6)     NOT NULL,
    [uninstalled_at] DATETIME2(6)     NULL,
    [status] VARCHAR(20)     NOT NULL DEFAULT 'ACTIVE',
    [active_key] AS (CASE WHEN uninstalled_at IS NULL THEN device_id END) PERSISTED,
    CONSTRAINT ck_unsigned_purifier_installation_installation_id CHECK ([installation_id] >= 0),
    CONSTRAINT ck_unsigned_purifier_installation_household_id CHECK ([household_id] >= 0),
    PRIMARY KEY (installation_id),
    CONSTRAINT fk_installation_device    FOREIGN KEY (device_id)    REFERENCES dbo.device (device_id),
    CONSTRAINT fk_installation_household FOREIGN KEY (household_id) REFERENCES dbo.household (household_id),
    CONSTRAINT ck_installation_status CHECK (status IN ('ACTIVE','REMOVED')),
    CONSTRAINT ck_installation_closed CHECK ((CASE WHEN status = 'ACTIVE' THEN 1 ELSE 0 END) = (CASE WHEN uninstalled_at IS NULL THEN 1 ELSE 0 END)),
    CONSTRAINT ck_installation_dates  CHECK (uninstalled_at IS NULL OR uninstalled_at > installed_at)
);
CREATE UNIQUE INDEX uk_installation_active ON dbo.purifier_installation (device_id) WHERE uninstalled_at IS NULL;
CREATE INDEX ix_installation_household ON dbo.purifier_installation (household_id);
GO
CREATE TABLE dbo.purifier_reading (
    [reading_id] BIGINT IDENTITY(1,1) NOT NULL,
    [installation_id] BIGINT NOT NULL,
    [device_event_id] VARCHAR(64)     NOT NULL,
    [metric_code] VARCHAR(40)     NOT NULL,
    [numeric_value] DECIMAL(14,4)   NULL,
    [state_value] VARCHAR(40)     NULL,
    [unit] VARCHAR(32)     NULL,
    [valid] BIT         NOT NULL,
    [device_time] DATETIME2(6)     NOT NULL,
    [received_at] DATETIME2(6)     NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT ck_unsigned_purifier_reading_reading_id CHECK ([reading_id] >= 0),
    CONSTRAINT ck_unsigned_purifier_reading_installation_id CHECK ([installation_id] >= 0),
    PRIMARY KEY (reading_id),
    CONSTRAINT uk_reading_event UNIQUE (installation_id, device_event_id, metric_code),
    CONSTRAINT uk_reading_installation UNIQUE (reading_id, installation_id),
    CONSTRAINT fk_reading_installation FOREIGN KEY (installation_id) REFERENCES dbo.purifier_installation (installation_id),
    CONSTRAINT ck_reading_metric CHECK (metric_code COLLATE Latin1_General_100_BIN2 LIKE '[A-Z]%' AND metric_code COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^A-Z0-9_]%' AND DATALENGTH(metric_code) = DATALENGTH(RTRIM(metric_code))),
    CONSTRAINT ck_reading_value  CHECK (valid = 0 OR numeric_value IS NOT NULL OR state_value IS NOT NULL)
);
CREATE INDEX ix_reading_time ON dbo.purifier_reading (installation_id, device_time);
GO
CREATE TABLE dbo.purifier_alert (
    [alert_id] BIGINT IDENTITY(1,1) NOT NULL,
    [installation_id] BIGINT NOT NULL,
    [trigger_reading_id] BIGINT NULL,
    [alert_type] VARCHAR(40)     NOT NULL,
    [status] VARCHAR(24)     NOT NULL DEFAULT 'OPEN',
    [dedupe_key] VARCHAR(80)     NOT NULL,
    [created_at] DATETIME2(6)     NOT NULL DEFAULT SYSUTCDATETIME(),
    [resolved_at] DATETIME2(6)     NULL,
    CONSTRAINT ck_unsigned_purifier_alert_alert_id CHECK ([alert_id] >= 0),
    CONSTRAINT ck_unsigned_purifier_alert_installation_id CHECK ([installation_id] >= 0),
    CONSTRAINT ck_unsigned_purifier_alert_trigger_reading_id CHECK ([trigger_reading_id] >= 0),
    PRIMARY KEY (alert_id),
    CONSTRAINT uk_alert_dedupe UNIQUE (installation_id, dedupe_key),
    CONSTRAINT fk_alert_installation FOREIGN KEY (installation_id) REFERENCES dbo.purifier_installation (installation_id),
    CONSTRAINT fk_alert_reading FOREIGN KEY (trigger_reading_id, installation_id)
                              REFERENCES dbo.purifier_reading (reading_id, installation_id),
    CONSTRAINT ck_alert_type     CHECK (alert_type COLLATE Latin1_General_100_BIN2 LIKE '[A-Z]%' AND alert_type COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^A-Z0-9_]%' AND DATALENGTH(alert_type) = DATALENGTH(RTRIM(alert_type))),
    CONSTRAINT ck_alert_status   CHECK (status IN ('OPEN','ACKNOWLEDGED','RESOLVED')),
    CONSTRAINT ck_alert_resolved CHECK ((CASE WHEN status = 'RESOLVED' THEN 1 ELSE 0 END) = (CASE WHEN resolved_at IS NOT NULL THEN 1 ELSE 0 END))
);

GO
ALTER TABLE dbo.notice DROP CONSTRAINT fk_notice_test;
GO
ALTER TABLE dbo.notice ALTER COLUMN test_id VARCHAR(40) NULL;
GO
ALTER TABLE dbo.notice ADD CONSTRAINT fk_notice_test FOREIGN KEY (test_id) REFERENCES dbo.test (test_id);
GO
ALTER TABLE dbo.notice DROP CONSTRAINT ck_enum_notice_event;
GO
ALTER TABLE dbo.notice ADD CONSTRAINT ck_enum_notice_event CHECK ([event] IN ('NEW_RESULT','RESULT_UPDATED','RETEST_NEEDED','PURIFIER_ALERT'));
GO
ALTER TABLE dbo.notice ADD purifier_alert_id BIGINT NULL;
GO
ALTER TABLE dbo.notice ADD CONSTRAINT fk_notice_alert FOREIGN KEY (purifier_alert_id) REFERENCES dbo.purifier_alert (alert_id);
GO
ALTER TABLE dbo.notice ADD CONSTRAINT ck_notice_one_target CHECK ((CASE WHEN test_id IS NULL THEN 1 ELSE 0 END) <> (CASE WHEN purifier_alert_id IS NULL THEN 1 ELSE 0 END));
GO
ALTER TABLE dbo.notice ADD CONSTRAINT ck_notice_alert_event CHECK ((CASE WHEN event = 'PURIFIER_ALERT' THEN 1 ELSE 0 END) = (CASE WHEN purifier_alert_id IS NOT NULL THEN 1 ELSE 0 END));
GO
CREATE TRIGGER dbo.trg_measurement_bu ON dbo.measurement AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'measurement: insert-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_measurement_bi ON dbo.measurement AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted WHERE derived_from_measurement_id=measurement_id) THROW 51000, 'Measurement cannot derive from itself', 1;
    IF EXISTS (SELECT 1 FROM inserted i WHERE i.probe_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.sensor_probe WHERE probe_id = i.probe_id AND device_id = (SELECT device_id FROM dbo.test WHERE test_id = i.test_id)))
        THROW 51000, 'measurement: probe belongs to another device', 1;
    IF EXISTS (SELECT 1 FROM inserted i WHERE i.probe_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.probe_capability WHERE probe_id = i.probe_id AND parameter = i.parameter))
        THROW 51000, 'measurement: probe has no capability for this parameter', 1;
    IF EXISTS (SELECT 1 FROM inserted i WHERE i.calibration_id IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM dbo.calibration WHERE calibration_id = i.calibration_id AND device_id = (SELECT device_id FROM dbo.test WHERE test_id = i.test_id)))
        THROW 51000, 'measurement: calibration belongs to another device', 1;
    IF EXISTS (SELECT 1 FROM inserted i WHERE (SELECT active FROM dbo.parameter_definition WHERE parameter_code = i.parameter) = 0)
        THROW 51000, 'measurement: parameter code is retired', 1;
END;
GO

CREATE TRIGGER dbo.trg_calibration_bi ON dbo.calibration AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i WHERE i.probe_id IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM dbo.sensor_probe WHERE probe_id = i.probe_id AND device_id = i.device_id))
        THROW 51000, 'calibration: probe belongs to another device', 1;
END;
GO

CREATE TRIGGER dbo.trg_test_bi ON dbo.test AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i WHERE (SELECT device_type FROM dbo.device WHERE device_id = i.device_id) <> 'WATER_TESTER')
        THROW 51000, 'test: only a WATER_TESTER device can upload water tests', 1;
    IF EXISTS (SELECT 1 FROM inserted i WHERE i.water_source_id IS NOT NULL
     AND (SELECT source_type FROM dbo.water_source WHERE water_source_id = i.water_source_id) <> i.source_type)
        THROW 51000, 'test: water_source type does not match test.source_type', 1;
END;
GO

CREATE TRIGGER dbo.trg_test_bu ON dbo.test AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT [test_id] FROM inserted EXCEPT SELECT [test_id] FROM deleted)
        THROW 51000, 'Primary key changes are not allowed', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[test_id]=d.[test_id] WHERE NOT (((d.test_id IS NULL AND i.test_id IS NULL) OR (d.test_id IS NOT NULL AND i.test_id IS NOT NULL AND d.test_id = i.test_id)) AND ((d.device_id IS NULL AND i.device_id IS NULL) OR (d.device_id IS NOT NULL AND i.device_id IS NOT NULL AND d.device_id = i.device_id))
          AND ((d.source_type IS NULL AND i.source_type IS NULL) OR (d.source_type IS NOT NULL AND i.source_type IS NOT NULL AND d.source_type = i.source_type)) AND ((d.intended_use IS NULL AND i.intended_use IS NULL) OR (d.intended_use IS NOT NULL AND i.intended_use IS NOT NULL AND d.intended_use = i.intended_use)) AND ((d.language IS NULL AND i.language IS NULL) OR (d.language IS NOT NULL AND i.language IS NOT NULL AND d.language = i.language))
          AND ((d.device_time IS NULL AND i.device_time IS NULL) OR (d.device_time IS NOT NULL AND i.device_time IS NOT NULL AND d.device_time = i.device_time)) AND ((d.received_at IS NULL AND i.received_at IS NULL) OR (d.received_at IS NOT NULL AND i.received_at IS NOT NULL AND d.received_at = i.received_at)) AND ((d.offline IS NULL AND i.offline IS NULL) OR (d.offline IS NOT NULL AND i.offline IS NOT NULL AND d.offline = i.offline))
          AND ((d.content_hash IS NULL AND i.content_hash IS NULL) OR (d.content_hash IS NOT NULL AND i.content_hash IS NOT NULL AND d.content_hash = i.content_hash)) AND ((d.claim_code_verifier IS NULL AND i.claim_code_verifier IS NULL) OR (d.claim_code_verifier IS NOT NULL AND i.claim_code_verifier IS NOT NULL AND d.claim_code_verifier = i.claim_code_verifier))
          AND ((d.claim_expires_at IS NULL AND i.claim_expires_at IS NULL) OR (d.claim_expires_at IS NOT NULL AND i.claim_expires_at IS NOT NULL AND d.claim_expires_at = i.claim_expires_at))))
        THROW 51000, 'test: uploaded values cannot change; only claimed_at may be set', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[test_id]=d.[test_id] WHERE d.water_source_id IS NOT NULL AND NOT (((d.water_source_id IS NULL AND i.water_source_id IS NULL) OR (d.water_source_id IS NOT NULL AND i.water_source_id IS NOT NULL AND d.water_source_id = i.water_source_id))))
        THROW 51000, 'test: water_source_id can only be set once', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[test_id]=d.[test_id] WHERE i.water_source_id IS NOT NULL AND d.water_source_id IS NULL
     AND (SELECT source_type FROM dbo.water_source WHERE water_source_id = i.water_source_id) <> i.source_type)
        THROW 51000, 'test: water_source type does not match test.source_type', 1;
END;
GO

CREATE TRIGGER dbo.trg_installation_bi ON dbo.purifier_installation AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i WHERE (SELECT device_type FROM dbo.device WHERE device_id = i.device_id) <> 'PURIFIER_MONITOR')
        THROW 51000, 'purifier_installation: device must be a PURIFIER_MONITOR', 1;
END;
GO

CREATE TRIGGER dbo.trg_installation_bu ON dbo.purifier_installation AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT [installation_id] FROM inserted EXCEPT SELECT [installation_id] FROM deleted)
        THROW 51000, 'Primary key changes are not allowed', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[installation_id]=d.[installation_id] WHERE NOT (((d.device_id IS NULL AND i.device_id IS NULL) OR (d.device_id IS NOT NULL AND i.device_id IS NOT NULL AND d.device_id = i.device_id)) AND ((d.household_id IS NULL AND i.household_id IS NULL) OR (d.household_id IS NOT NULL AND i.household_id IS NOT NULL AND d.household_id = i.household_id)) AND ((d.installed_at IS NULL AND i.installed_at IS NULL) OR (d.installed_at IS NOT NULL AND i.installed_at IS NOT NULL AND d.installed_at = i.installed_at)))
     OR d.uninstalled_at IS NOT NULL)
        THROW 51000, 'purifier_installation: only an active installation can be closed', 1;
END;
GO

CREATE TRIGGER dbo.trg_installation_bd ON dbo.purifier_installation AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'purifier_installation: never deleted; set uninstalled_at', 1;
END;
GO

CREATE TRIGGER dbo.trg_purifier_reading_bu ON dbo.purifier_reading AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'purifier_reading: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_purifier_reading_bd ON dbo.purifier_reading AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'purifier_reading: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_purifier_alert_bu ON dbo.purifier_alert AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT [alert_id] FROM inserted EXCEPT SELECT [alert_id] FROM deleted)
        THROW 51000, 'Primary key changes are not allowed', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[alert_id]=d.[alert_id] WHERE NOT (((d.installation_id IS NULL AND i.installation_id IS NULL) OR (d.installation_id IS NOT NULL AND i.installation_id IS NOT NULL AND d.installation_id = i.installation_id)) AND ((d.trigger_reading_id IS NULL AND i.trigger_reading_id IS NULL) OR (d.trigger_reading_id IS NOT NULL AND i.trigger_reading_id IS NOT NULL AND d.trigger_reading_id = i.trigger_reading_id))
          AND ((d.alert_type IS NULL AND i.alert_type IS NULL) OR (d.alert_type IS NOT NULL AND i.alert_type IS NOT NULL AND d.alert_type = i.alert_type)) AND ((d.dedupe_key IS NULL AND i.dedupe_key IS NULL) OR (d.dedupe_key IS NOT NULL AND i.dedupe_key IS NOT NULL AND d.dedupe_key = i.dedupe_key)) AND ((d.created_at IS NULL AND i.created_at IS NULL) OR (d.created_at IS NOT NULL AND i.created_at IS NOT NULL AND d.created_at = i.created_at))))
        THROW 51000, 'purifier_alert: only status and resolved_at can change', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[alert_id]=d.[alert_id] WHERE d.status <> i.status AND NOT ((d.status = 'OPEN' AND i.status IN ('ACKNOWLEDGED','RESOLVED'))
                                       OR (d.status = 'ACKNOWLEDGED' AND i.status = 'RESOLVED')))
        THROW 51000, 'purifier_alert: status can only move forward', 1;
END;
GO

CREATE TRIGGER dbo.trg_purifier_alert_bd ON dbo.purifier_alert AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'purifier_alert: never deleted', 1;
END;
GO

COMMIT TRANSACTION;
GO
PRINT 'V003 completed';
GO
