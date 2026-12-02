:ON ERROR EXIT
-- =====================================================================
-- FLOH2O | SQL Server 2019+ | V004: tighten reading provenance and units
-- Run using SSMS (Query > SQLCMD Mode) or: sqlcmd -S . -d smart_water -b -i SQLServer_V004.sql
-- Needs V001, V002 and V003. Back up first. Do not run twice.
--
-- What it fixes (data dictionary review, Nov 2026):
--   H1  calibration.probe_id is back-filled for old rows, required for new ones,
--       and made NOT NULL when every row has a probe.
--   H2  a reading's calibration must be for the same parameter and the same probe.
--   H3  a DIRECT or COLORIMETRIC reading must name its probe; the probe must have
--       been installed when the test was taken, and the method must match what
--       the probe can do (DIRECT vs DERIVED).
--   H4  COLOUR gets its canonical unit (Hazen).
--   H5  units must match parameter_definition.canonical_unit:
--       readings and rule limits on insert, lab results when they are VERIFIED
--       (a wrong unit can still be entered, caught and RETURNED, as in the sample data).
--   Also: calibrations become append-only, only one PUBLISHED rule/message/treatment
--   set at a time, and a water source must belong to a site or a household.
--
-- Old rows are not re-checked by the new triggers (triggers only see new rows),
-- so history loaded before V004 stays as it is. The sample data passes every new rule.
-- =====================================================================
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
IF OBJECT_ID(N'dbo.parameter_definition', N'U') IS NULL THROW 51000, 'V004 requires V003', 1;
IF OBJECT_ID(N'dbo.trg_calibration_bu', N'TR') IS NOT NULL THROW 51000, 'V004 has already been applied', 1;
GO
BEGIN TRANSACTION;
GO

-- ---------------------------------------------------------------------
-- H4 · COLOUR is measured and limited in Hazen units
-- ---------------------------------------------------------------------
UPDATE dbo.parameter_definition SET canonical_unit = 'Hazen' WHERE parameter_code = 'COLOUR' AND canonical_unit IS NULL;
GO

-- ---------------------------------------------------------------------
-- H1 · back-fill calibration.probe_id
-- A calibration gets a probe only when exactly one probe fits: same device,
-- able to measure the parameter directly, and installed on the day it was calibrated.
-- ---------------------------------------------------------------------
WITH candidates AS (
    SELECT c.calibration_id, sp.probe_id,
           COUNT(*) OVER (PARTITION BY c.calibration_id) AS matches
    FROM dbo.calibration c
    JOIN dbo.sensor_probe sp     ON sp.device_id = c.device_id
    JOIN dbo.probe_capability pc ON pc.probe_id = sp.probe_id AND pc.parameter = c.parameter AND pc.output_mode = 'DIRECT'
    WHERE c.probe_id IS NULL
      AND sp.installed_at IS NOT NULL
      AND sp.installed_at <= c.done_at
      AND (sp.removed_at IS NULL OR sp.removed_at > c.done_at)
)
UPDATE c SET probe_id = x.probe_id
FROM dbo.calibration c
JOIN candidates x ON x.calibration_id = c.calibration_id AND x.matches = 1;
GO

-- Make probe_id NOT NULL only if every calibration now has a probe.
-- If some could not be matched, they are listed and the column stays NULL-able;
-- the trigger below still requires a probe on every NEW calibration.
IF NOT EXISTS (SELECT 1 FROM dbo.calibration WHERE probe_id IS NULL)
BEGIN
    EXEC (N'ALTER TABLE dbo.calibration DROP CONSTRAINT fk_calibration_probe;');
    EXEC (N'ALTER TABLE dbo.calibration ALTER COLUMN probe_id BIGINT NOT NULL;');
    EXEC (N'ALTER TABLE dbo.calibration WITH CHECK ADD CONSTRAINT fk_calibration_probe FOREIGN KEY (probe_id) REFERENCES dbo.sensor_probe (probe_id);');
    PRINT 'calibration.probe_id is now NOT NULL';
END
ELSE
BEGIN
    PRINT 'Some calibrations could not be matched to a probe; probe_id stays NULL-able for them:';
    SELECT calibration_id, device_id, parameter, done_at FROM dbo.calibration WHERE probe_id IS NULL;
END
GO

-- ---------------------------------------------------------------------
-- Also · a water source must belong to a site (well) or a household (tap)
-- ---------------------------------------------------------------------
ALTER TABLE dbo.water_source WITH CHECK ADD CONSTRAINT ck_source_owner CHECK (site_id IS NOT NULL OR household_id IS NOT NULL);
GO

-- ---------------------------------------------------------------------
-- Also · only one PUBLISHED version of each kind of content at a time
-- (publish the new set and retire the old one in the same transaction:
--  retire first, then publish)
-- ---------------------------------------------------------------------
CREATE UNIQUE INDEX ux_rule_set_one_published      ON dbo.rule_set (status)      WHERE status = 'PUBLISHED';
CREATE UNIQUE INDEX ux_message_set_one_published   ON dbo.message_set (status)   WHERE status = 'PUBLISHED';
CREATE UNIQUE INDEX ux_treatment_set_one_published ON dbo.treatment_set (status) WHERE status = 'PUBLISHED';
GO

-- ---------------------------------------------------------------------
-- H1 · new calibrations must name a probe that fits
-- ---------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_calibration_bi ON dbo.calibration AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted WHERE probe_id IS NULL)
        THROW 51000, 'calibration: name the probe that was calibrated', 1;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE NOT EXISTS (SELECT 1 FROM dbo.sensor_probe sp WHERE sp.probe_id = i.probe_id AND sp.device_id = i.device_id))
        THROW 51000, 'calibration: probe belongs to another device', 1;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE NOT EXISTS (SELECT 1 FROM dbo.probe_capability pc
                                 WHERE pc.probe_id = i.probe_id AND pc.parameter = i.parameter AND pc.output_mode = 'DIRECT'))
        THROW 51000, 'calibration: this probe does not measure that parameter directly', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.sensor_probe sp ON sp.probe_id = i.probe_id
               WHERE sp.installed_at IS NULL OR sp.installed_at > i.done_at
                  OR (sp.removed_at IS NOT NULL AND sp.removed_at <= i.done_at))
        THROW 51000, 'calibration: the probe was not installed when it was calibrated', 1;
END;
GO

-- calibrations are evidence: never edited, never deleted (record a new one instead)
CREATE OR ALTER TRIGGER dbo.trg_calibration_bu ON dbo.calibration AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'calibration: append-only; record a new calibration instead', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_calibration_bd ON dbo.calibration AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'calibration: append-only', 1;
END;
GO

-- ---------------------------------------------------------------------
-- H2 + H3 + H5 · every new reading carries checkable provenance
-- (replaces the V003 trigger; the V003 checks are kept at the top)
-- ---------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_measurement_bi ON dbo.measurement AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    -- V003 checks
    IF EXISTS (SELECT 1 FROM inserted WHERE derived_from_measurement_id = measurement_id)
        THROW 51000, 'measurement: a reading cannot be derived from itself', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.test t ON t.test_id = i.test_id
               WHERE i.probe_id IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM dbo.sensor_probe sp WHERE sp.probe_id = i.probe_id AND sp.device_id = t.device_id))
        THROW 51000, 'measurement: probe belongs to another device', 1;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE i.probe_id IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM dbo.probe_capability pc WHERE pc.probe_id = i.probe_id AND pc.parameter = i.parameter))
        THROW 51000, 'measurement: probe has no capability for this parameter', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.test t ON t.test_id = i.test_id
               WHERE i.calibration_id IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM dbo.calibration c WHERE c.calibration_id = i.calibration_id AND c.device_id = t.device_id))
        THROW 51000, 'measurement: calibration belongs to another device', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.parameter_definition p ON p.parameter_code = i.parameter WHERE p.active = 0)
        THROW 51000, 'measurement: parameter code is retired', 1;

    -- H3 · a measured reading must say which probe measured it
    IF EXISTS (SELECT 1 FROM inserted WHERE measurement_method IN ('DIRECT', 'COLORIMETRIC') AND probe_id IS NULL)
        THROW 51000, 'measurement: a DIRECT or COLORIMETRIC reading must name its probe', 1;
    -- H3 · the method must match what the probe can do for this parameter
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN dbo.probe_capability pc ON pc.probe_id = i.probe_id AND pc.parameter = i.parameter
               WHERE (i.measurement_method = 'DERIVED' AND pc.output_mode <> 'DERIVED')
                  OR (i.measurement_method IN ('DIRECT', 'COLORIMETRIC') AND pc.output_mode <> 'DIRECT'))
        THROW 51000, 'measurement: method does not match the probe capability (DIRECT vs DERIVED)', 1;
    -- H3 · the probe must have been fitted when the water was tested
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN dbo.test t          ON t.test_id = i.test_id
               JOIN dbo.sensor_probe sp ON sp.probe_id = i.probe_id
               WHERE sp.installed_at IS NULL OR sp.installed_at > t.device_time
                  OR (sp.removed_at IS NOT NULL AND sp.removed_at <= t.device_time))
        THROW 51000, 'measurement: the probe was not installed when the test was taken', 1;
    -- H2 · the calibration must be for this parameter and this probe
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN dbo.calibration c ON c.calibration_id = i.calibration_id
               WHERE c.parameter <> i.parameter
                  OR (i.probe_id IS NOT NULL AND c.probe_id IS NOT NULL AND c.probe_id <> i.probe_id))
        THROW 51000, 'measurement: calibration is for another parameter or another probe', 1;
    -- H5 · the unit must be the parameter's canonical unit (exact match)
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN dbo.parameter_definition p ON p.parameter_code = i.parameter
               WHERE p.canonical_unit IS NOT NULL
                 AND i.unit COLLATE Latin1_General_100_BIN2 <> p.canonical_unit COLLATE Latin1_General_100_BIN2)
        THROW 51000, 'measurement: unit must be the canonical unit in parameter_definition', 1;
END;
GO

-- ---------------------------------------------------------------------
-- H5 · rule limits must be written in the canonical unit
-- ---------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_rule_limit_unit ON dbo.rule_limit AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r
               JOIN dbo.parameter_definition p ON p.parameter_code = r.parameter
               WHERE p.canonical_unit IS NOT NULL
                 AND r.unit COLLATE Latin1_General_100_BIN2 <> p.canonical_unit COLLATE Latin1_General_100_BIN2)
        THROW 51000, 'rule_limit: unit must be the canonical unit in parameter_definition', 1;
END;
GO

-- ---------------------------------------------------------------------
-- H5 · a lab result can only be VERIFIED in the canonical unit
-- (a wrong unit can still be entered; the reviewer RETURNs it, the lab
--  submits a corrected version, as with lab results 4 and 5 in the sample data)
-- ---------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_lab_result_unit ON dbo.lab_result AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN deleted d                  ON d.lab_result_id = i.lab_result_id
               JOIN dbo.parameter_definition p ON p.parameter_code = i.parameter
               WHERE i.state = 'VERIFIED' AND d.state <> 'VERIFIED'
                 AND p.canonical_unit IS NOT NULL
                 AND i.unit COLLATE Latin1_General_100_BIN2 <> p.canonical_unit COLLATE Latin1_General_100_BIN2)
        THROW 51000, 'lab_result: convert to the canonical unit before verifying; return it to the lab instead', 1;
END;
GO

COMMIT TRANSACTION;
GO
PRINT 'V004 completed';
GO

-- quick check after V004 (expect 0 in every column)
SELECT
  (SELECT COUNT(*) FROM dbo.calibration WHERE probe_id IS NULL)                                           AS calibrations_without_probe,
  (SELECT COUNT(*) FROM dbo.parameter_definition WHERE parameter_code = 'COLOUR' AND canonical_unit IS NULL) AS colour_without_unit,
  (SELECT COUNT(*) - 1 FROM dbo.rule_set WHERE status = 'PUBLISHED')                                      AS extra_published_rule_sets;
GO
