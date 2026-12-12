:ON ERROR EXIT
-- =====================================================================
-- Smart Water Intelligence (FLOH2O) · SAMPLE DATA v2.1 · SQL Server 2019+
-- Converted from seed_sample_data_v2.1.sql (MySQL). Same rows, same story.
-- Needs: SQLServer_V001, V002 and V003 (and optionally V004) run first on an EMPTY smart_water.
-- Works both before and after V004: every row passes the stricter V004 rules.
-- Run in SSMS (Query > SQLCMD Mode on) or: sqlcmd -S . -d smart_water -b -i <this file>
--
-- Every table gets at least 5 rows. The rows tell one connected story:
-- 5 sites, 5 water-testing robots, 5 purifier monitors, 8 water tests,
-- lab results with two-person review, assessments, findings, treatment advice,
-- notices and purifier alerts. Names, readings, keys and hashes are made up.
-- Tamil and Sinhala texts are placeholders until reviewers approve them.
-- Explicit IDs are inserted with SET IDENTITY_INSERT so the queries can refer to them.
-- =====================================================================
USE [smart_water];
GO
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON; SET ANSI_PADDING ON; SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON; SET ARITHABORT ON; SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;
SET NOCOUNT ON;
GO
IF OBJECT_ID(N'dbo.purifier_alert', N'U') IS NULL THROW 51000, 'Run SQLServer_V001, V002 and V003 first', 1;
IF EXISTS (SELECT 1 FROM dbo.site) THROW 51000, 'Sample data needs an empty database (site already has rows)', 1;
GO
BEGIN TRANSACTION;
-- ---------------------------------------------------------------------
-- Step 1 · People and places
-- ---------------------------------------------------------------------
-- 01 · site
SET IDENTITY_INSERT dbo.site ON;
INSERT INTO dbo.site (site_id, name, district) VALUES
  (1, 'Nallur East', 'Jaffna'),
  (2, 'Chunnakam', 'Jaffna'),
  (3, 'Point Pedro', 'Jaffna'),
  (4, 'Kopay North', 'Jaffna'),
  (5, 'Kilinochchi Town', 'Kilinochchi');
SET IDENTITY_INSERT dbo.site OFF;

-- 02 · household
SET IDENTITY_INSERT dbo.household ON;
INSERT INTO dbo.household (household_id, label, contact_phone) VALUES
  (1, 'Nallur house 12', '+94771234501'),
  (2, 'Chunnakam house 4', '+94771234502'),
  (3, 'Point Pedro house 9', NULL),
  (4, 'Kopay house 21', '+94771234504'),
  (5, 'Kilinochchi house 7', '+94771234505');
SET IDENTITY_INSERT dbo.household OFF;

-- 03 · user_account (2 technicians, 2 lab reviewers, 1 admin, 5 family members)
SET IDENTITY_INSERT dbo.user_account ON;
INSERT INTO dbo.user_account (user_id, username, role, pin_hash, failed_count, locked_until, household_id) VALUES
  (1, 'tech.kumar', 'TECHNICIAN', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, NULL),
  (2, 'tech.priya', 'TECHNICIAN', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, NULL),
  (3, 'rev.nila', 'LAB_REVIEWER', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, NULL),
  (4, 'rev.suresh', 'LAB_REVIEWER', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, NULL),
  (5, 'admin.maremutt', 'ADMIN', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, NULL),
  (6, 'family.nallur12', 'HOUSEHOLD', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, 1),
  (7, 'family.chunnakam4', 'HOUSEHOLD', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, 2),
  (8, 'family.pointpedro9', 'HOUSEHOLD', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, 3),
  (9, 'family.kopay21', 'HOUSEHOLD', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, 4),
  (10, 'family.kilinochchi7', 'HOUSEHOLD', '$argon2id$v=19$m=65536,t=3,p=4$c2FtcGxlc2FsdA$sample-hash-not-a-real-pin', 0, NULL, 5);
SET IDENTITY_INSERT dbo.user_account OFF;

-- 04 · technician_site
INSERT INTO dbo.technician_site (user_id, site_id) VALUES
  (1, 1),
  (1, 2),
  (1, 4),
  (2, 3),
  (2, 5);

-- 05 · invitation (one still unused)
SET IDENTITY_INSERT dbo.invitation ON;
INSERT INTO dbo.invitation (invitation_id, household_id, code_verifier, expires_at, used_at, issued_by) VALUES
  (1, 1, '2a4d58777251b8ae76402789e6c0690223beae05002ba57e6d8490c5d132ffdb', '2026-10-08 03:30:00', '2026-10-02 04:45:00', 1),
  (2, 2, '55db4c920deaccbe9c752075df9e046e4a9db8747106a97c09b62d275aa43f70', '2026-10-09 03:30:00', '2026-10-03 11:10:00', 1),
  (3, 3, '04ca0127c22b25b8b14b0eaab9d7b61dfe55da96df1176cade4b50139b1c2d2d', '2026-10-10 03:30:00', '2026-10-05 02:35:00', 2),
  (4, 4, '80b3467f02a82f0f627f447a41c5792bf55a8330f3e635a59418d9459f7790b1', '2026-10-12 03:30:00', '2026-10-06 12:50:00', 1),
  (5, 5, '120cdc582d38b6746c521c8112591367c8110547dc0a2efb25a7b5c2b5d4625f', '2026-12-01 03:30:00', NULL, 5);
SET IDENTITY_INSERT dbo.invitation OFF;

-- ---------------------------------------------------------------------
-- Step 2 · Devices
-- ---------------------------------------------------------------------
-- 06 · device: 5 water testers (Device 1, robot 5 in for repair) + 5 purifier monitors (Device 2; site optional)
INSERT INTO dbo.device (device_id, device_type, site_id, key_ref, status, firmware_version) VALUES
  ('SWI-D1-0001', 'WATER_TESTER', 1, 'kv://devices/SWI-D1-0001', 'ACTIVE', '1.4.2'),
  ('SWI-D1-0002', 'WATER_TESTER', 2, 'kv://devices/SWI-D1-0002', 'ACTIVE', '1.4.2'),
  ('SWI-D1-0003', 'WATER_TESTER', 3, 'kv://devices/SWI-D1-0003', 'ACTIVE', '1.4.2'),
  ('SWI-D1-0004', 'WATER_TESTER', 4, 'kv://devices/SWI-D1-0004', 'ACTIVE', '1.4.1'),
  ('SWI-D1-0005', 'WATER_TESTER', 5, 'kv://devices/SWI-D1-0005', 'MAINTENANCE', '1.4.1'),
  ('SWI-D2-0001', 'PURIFIER_MONITOR', NULL, 'kv://devices/SWI-D2-0001', 'ACTIVE', '0.9.0'),
  ('SWI-D2-0002', 'PURIFIER_MONITOR', NULL, 'kv://devices/SWI-D2-0002', 'ACTIVE', '0.9.0'),
  ('SWI-D2-0003', 'PURIFIER_MONITOR', NULL, 'kv://devices/SWI-D2-0003', 'ACTIVE', '0.9.0'),
  ('SWI-D2-0004', 'PURIFIER_MONITOR', 5, 'kv://devices/SWI-D2-0004', 'ACTIVE', '0.9.1'),
  ('SWI-D2-0005', 'PURIFIER_MONITOR', NULL, 'kv://devices/SWI-D2-0005', 'RETIRED', '0.8.0');

-- 07 · device_nonce
INSERT INTO dbo.device_nonce (device_id, nonce, seen_at) VALUES
  ('SWI-D1-0001', '9f98cf092abac14ed88594199eba9711', '2026-11-10 04:30:00'),
  ('SWI-D1-0002', '8c58b093faee8b1b64fb03fbbba3d488', '2026-11-11 04:30:00'),
  ('SWI-D1-0003', 'bf2a18af8e1433b452dd7a20d412d4e7', '2026-11-12 04:30:00'),
  ('SWI-D1-0004', '64af2f2543d925e5db30b364c27faf42', '2026-11-13 04:30:00'),
  ('SWI-D1-0005', '0a5b55d7b1cf924be5f11ccb903a7d1a', '2026-11-14 04:30:00'),
  ('SWI-D2-0001', 'ecc41166810bed275428a772fc8a4d37', '2026-11-15 04:30:00'),
  ('SWI-D2-0002', '3a76b64b97d9990aa01177270d20e051', '2026-11-16 04:30:00');

-- NEW · sensor_probe (models and serials unknown until hardware is chosen; robot 1's colour module is only PLANNED; robot 5's pH probe was removed after it failed)
SET IDENTITY_INSERT dbo.sensor_probe ON;
INSERT INTO dbo.sensor_probe (probe_id, device_id, probe_label, probe_kind, model, serial_number, status, installed_at, removed_at) VALUES
  (1, 'SWI-D1-0001', 'PH-01', 'pH electrode', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (2, 'SWI-D1-0001', 'EC-01', 'conductivity cell', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (3, 'SWI-D1-0001', 'TURB-01', 'turbidity module', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (4, 'SWI-D1-0001', 'TEMP-01', 'temperature sensor', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (5, 'SWI-D1-0001', 'COL-01', 'colorimetric module', NULL, NULL, 'PLANNED', NULL, NULL),
  (6, 'SWI-D1-0002', 'PH-01', 'pH electrode', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (7, 'SWI-D1-0002', 'EC-01', 'conductivity cell', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (8, 'SWI-D1-0002', 'TURB-01', 'turbidity module', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (9, 'SWI-D1-0002', 'TEMP-01', 'temperature sensor', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (10, 'SWI-D1-0003', 'PH-01', 'pH electrode', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (11, 'SWI-D1-0003', 'EC-01', 'conductivity cell', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (12, 'SWI-D1-0003', 'TURB-01', 'turbidity module', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (13, 'SWI-D1-0003', 'TEMP-01', 'temperature sensor', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (14, 'SWI-D1-0004', 'PH-01', 'pH electrode', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (15, 'SWI-D1-0004', 'EC-01', 'conductivity cell', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (16, 'SWI-D1-0004', 'TURB-01', 'turbidity module', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (17, 'SWI-D1-0004', 'TEMP-01', 'temperature sensor', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (18, 'SWI-D1-0005', 'PH-01', 'pH electrode', NULL, NULL, 'REMOVED', '2026-10-25 03:30:00', '2026-11-12 06:30:00'),
  (19, 'SWI-D1-0005', 'EC-01', 'conductivity cell', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (20, 'SWI-D1-0005', 'TURB-01', 'turbidity module', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL),
  (21, 'SWI-D1-0005', 'TEMP-01', 'temperature sensor', NULL, NULL, 'INSTALLED', '2026-10-25 03:30:00', NULL);
SET IDENTITY_INSERT dbo.sensor_probe OFF;

-- NEW · probe_capability (one EC cell gives EC directly and TDS derived)
INSERT INTO dbo.probe_capability (probe_id, parameter, output_mode) VALUES
  (1, 'PH', 'DIRECT'),
  (2, 'EC', 'DIRECT'),
  (2, 'TDS', 'DERIVED'),
  (3, 'TURBIDITY', 'DIRECT'),
  (4, 'TEMPERATURE', 'DIRECT'),
  (5, 'COLOUR', 'DIRECT'),
  (6, 'PH', 'DIRECT'),
  (7, 'EC', 'DIRECT'),
  (7, 'TDS', 'DERIVED'),
  (8, 'TURBIDITY', 'DIRECT'),
  (9, 'TEMPERATURE', 'DIRECT'),
  (10, 'PH', 'DIRECT'),
  (11, 'EC', 'DIRECT'),
  (11, 'TDS', 'DERIVED'),
  (12, 'TURBIDITY', 'DIRECT'),
  (13, 'TEMPERATURE', 'DIRECT'),
  (14, 'PH', 'DIRECT'),
  (15, 'EC', 'DIRECT'),
  (15, 'TDS', 'DERIVED'),
  (16, 'TURBIDITY', 'DIRECT'),
  (17, 'TEMPERATURE', 'DIRECT'),
  (18, 'PH', 'DIRECT'),
  (19, 'EC', 'DIRECT'),
  (19, 'TDS', 'DERIVED'),
  (20, 'TURBIDITY', 'DIRECT'),
  (21, 'TEMPERATURE', 'DIRECT');

-- 08 · calibration of each probe (pH buffers 4.01 / 7.00 / 10.01, EC standards 1413 / 12880 uS/cm)
SET IDENTITY_INSERT dbo.calibration ON;
INSERT INTO dbo.calibration (calibration_id, device_id, probe_id, technician_id, parameter, points, done_at, due_at) VALUES
  (1, 'SWI-D1-0001', 1, 1, 'PH', '[{"ref": 4.01, "read": 4.05}, {"ref": 7.0, "read": 7.02}, {"ref": 10.01, "read": 9.97}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00'),
  (2, 'SWI-D1-0001', 2, 1, 'EC', '[{"ref": 1413, "read": 1398}, {"ref": 12880, "read": 12790}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00'),
  (3, 'SWI-D1-0001', 3, 1, 'TURBIDITY', '[{"ref": 0, "read": 0.1}, {"ref": 20, "read": 19.6}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00'),
  (4, 'SWI-D1-0002', 6, 1, 'PH', '[{"ref": 4.01, "read": 4.05}, {"ref": 7.0, "read": 7.02}, {"ref": 10.01, "read": 9.97}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00'),
  (5, 'SWI-D1-0002', 7, 1, 'EC', '[{"ref": 1413, "read": 1398}, {"ref": 12880, "read": 12790}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00'),
  (6, 'SWI-D1-0003', 10, 2, 'PH', '[{"ref": 4.01, "read": 4.05}, {"ref": 7.0, "read": 7.02}, {"ref": 10.01, "read": 9.97}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00'),
  (7, 'SWI-D1-0003', 11, 2, 'EC', '[{"ref": 1413, "read": 1398}, {"ref": 12880, "read": 12790}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00'),
  (8, 'SWI-D1-0004', 14, 1, 'PH', '[{"ref": 4.01, "read": 4.05}, {"ref": 7.0, "read": 7.02}, {"ref": 10.01, "read": 9.97}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00'),
  (9, 'SWI-D1-0004', 16, 1, 'TURBIDITY', '[{"ref": 0, "read": 0.1}, {"ref": 20, "read": 19.6}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00'),
  (10, 'SWI-D1-0005', 18, 2, 'PH', '[{"ref": 4.01, "read": 4.05}, {"ref": 7.0, "read": 7.02}, {"ref": 10.01, "read": 9.97}]', '2026-11-01 03:30:00', '2026-12-01 03:30:00');
SET IDENTITY_INSERT dbo.calibration OFF;

-- NEW · water_source (exact coordinates only for a shared public well; one retired tap)
SET IDENTITY_INSERT dbo.water_source ON;
INSERT INTO dbo.water_source (water_source_id, site_id, household_id, label, source_type, latitude, longitude, active) VALUES
  (1, 1, 1, 'Nallur house 12 - front well', 'WELL', NULL, NULL, 1),
  (2, 2, 2, 'Chunnakam house 4 - well', 'WELL', NULL, NULL, 1),
  (3, 3, 3, 'Point Pedro house 9 - tap', 'TAP', NULL, NULL, 1),
  (4, 4, 4, 'Kopay house 21 - well', 'WELL', NULL, NULL, 1),
  (5, 5, 5, 'Kilinochchi house 7 - well', 'WELL', NULL, NULL, 1),
  (6, 1, 1, 'Nallur house 12 - back well', 'WELL', NULL, NULL, 1),
  (7, 2, NULL, 'Chunnakam school well (shared)', 'WELL', 9.7412, 80.0345, 1),
  (8, 3, NULL, 'Point Pedro old roadside tap', 'TAP', NULL, NULL, 0);
SET IDENTITY_INSERT dbo.water_source OFF;

-- ---------------------------------------------------------------------
-- Step 3 · Sources and rules
-- ---------------------------------------------------------------------
-- 09 · source_reference
SET IDENTITY_INSERT dbo.source_reference ON;
INSERT INTO dbo.source_reference (source_ref_id, citation, url, accessed_on) VALUES
  (1, 'SLS 614:2013 Specification for potable water, Sri Lanka Standards Institution (Tables 1-3)', NULL, '2026-10-20'),
  (2, 'WHO Guidelines for drinking-water quality, 4th edition incorporating the 1st and 2nd addenda (2022)', 'https://www.who.int/publications/i/item/9789240045064', '2026-10-20'),
  (3, 'APHA/AWWA/WEF Standard Methods for the Examination of Water and Wastewater (methods named in SLS 614)', NULL, '2026-10-20'),
  (4, 'Team Rule Source Register v3 (TRS) - screening triggers and support rules', NULL, '2026-11-01'),
  (5, 'Team decision D12 - household treatment categories (draft, pending review)', NULL, '2026-11-15');
SET IDENTITY_INSERT dbo.source_reference OFF;

-- 10 · rule_set: all start as DRAFT (rules can only be added while DRAFT); published / retired below
INSERT INTO dbo.rule_set (version, status, approval_ref, effective_from, lab_max_age_days) VALUES
  (1, 'DRAFT', NULL, '2026-08-01', 30),
  (2, 'DRAFT', NULL, '2026-09-01', 30),
  (3, 'DRAFT', NULL, '2026-11-01', 30),
  (4, 'DRAFT', NULL, NULL, 30),
  (5, 'DRAFT', NULL, NULL, 21);

-- 11 · rule_limit (set 3 = current SLS 614 rules)
SET IDENTITY_INSERT dbo.rule_limit ON;
INSERT INTO dbo.rule_limit (rule_limit_id, rule_set_version, parameter, source_type, intended_use, rule_type, operator, min_value, max_value, unit, finding_code, finding_code_low, citation) VALUES
  (1, 1, 'PH', 'ANY', 'ANY', 'COMPLIANCE', 'RANGE', 6.5, 8.5, 'pH', 'PH_HIGH', 'PH_LOW', 'Pilot TRS-1 (teaching value)'),
  (2, 1, 'EC', 'ANY', 'ANY', 'SCREENING', 'MAX', NULL, 750, N'µS/cm', 'EC_HIGH', NULL, 'Pilot TRS-1 (teaching value)'),
  (3, 2, 'PH', 'ANY', 'ANY', 'COMPLIANCE', 'RANGE', 6.5, 8.5, 'pH', 'PH_HIGH', 'PH_LOW', 'TRS-2'),
  (4, 2, 'TURBIDITY', 'ANY', 'ANY', 'COMPLIANCE', 'MAX', NULL, 2, 'NTU', 'TURBIDITY_HIGH', NULL, 'TRS-2'),
  (5, 3, 'PH', 'ANY', 'ANY', 'COMPLIANCE', 'RANGE', 6.5, 8.5, 'pH', 'PH_HIGH', 'PH_LOW', N'SLS 614 Table 1 (v): pH at 25 °C, 6.5 to 8.5'),
  (6, 3, 'TURBIDITY', 'ANY', 'ANY', 'COMPLIANCE', 'MAX', NULL, 2, 'NTU', 'TURBIDITY_HIGH', NULL, 'SLS 614 Table 1 (iv): turbidity max 2 NTU'),
  (7, 3, 'COLOUR', 'ANY', 'ANY', 'COMPLIANCE', 'MAX', NULL, 15, 'Hazen', 'COLOUR_HIGH', NULL, 'SLS 614 Table 1 (i): colour max 15 Hazen units'),
  (8, 3, 'TDS', 'ANY', 'ANY', 'COMPLIANCE', 'MAX', NULL, 500, 'mg/L', 'TDS_HIGH', NULL, 'SLS 614 Table 2 (xxi): total dissolved solids max 500 mg/L'),
  (9, 3, 'HARDNESS', 'ANY', 'ANY', 'COMPLIANCE', 'MAX', NULL, 250, 'mg/L as CaCO3', 'HARDNESS_HIGH', NULL, 'SLS 614 Table 2 (xxii): total hardness max 250 mg/L as CaCO3'),
  (10, 3, 'EC', 'ANY', 'ANY', 'SCREENING', 'MAX', NULL, 750, N'µS/cm', 'EC_HIGH', NULL, 'TRS v3: screening trigger only; SLS 614 sets no conductivity limit'),
  (11, 3, 'TEMPERATURE', 'ANY', 'ANY', 'SUPPORT_ONLY', 'RANGE', 0, 45, N'°C', 'TEMP_OUT_OF_RANGE', 'TEMP_LOW', 'TRS v3: probe working range, used for pH/EC compensation'),
  (12, 4, 'PH', 'ANY', 'ANY', 'COMPLIANCE', 'RANGE', 6.5, 8.5, 'pH', 'PH_HIGH', 'PH_LOW', 'SLS 614 Table 1 (v)'),
  (13, 5, 'PH', 'ANY', 'ANY', 'COMPLIANCE', 'RANGE', 6.5, 8.5, 'pH', 'PH_HIGH', 'PH_LOW', 'SLS 614 Table 1 (v)');
SET IDENTITY_INSERT dbo.rule_limit OFF;

-- 12 · required_test: tests needed before a result can be complete
SET IDENTITY_INSERT dbo.required_test ON;
INSERT INTO dbo.required_test (required_test_id, rule_set_version, source_type, intended_use, parameter) VALUES
  (1, 3, 'WELL', 'DRINKING', 'PH'),
  (2, 3, 'WELL', 'DRINKING', 'TURBIDITY'),
  (3, 3, 'WELL', 'DRINKING', 'COLOUR'),
  (4, 3, 'WELL', 'DRINKING', 'TDS'),
  (5, 3, 'WELL', 'DRINKING', 'HARDNESS'),
  (6, 3, 'TAP', 'DRINKING', 'PH'),
  (7, 3, 'TAP', 'DRINKING', 'TURBIDITY'),
  (8, 3, 'TAP', 'DRINKING', 'COLOUR');
SET IDENTITY_INSERT dbo.required_test OFF;

-- publish / retire the rule sets (triggers allow DRAFT -> PUBLISHED -> RETIRED only)
-- one PUBLISHED set at a time: retire the old set, then publish the next
UPDATE dbo.rule_set SET status='PUBLISHED', approval_ref='TRS-1 pilot sign-off' WHERE version=1;
UPDATE dbo.rule_set SET status='RETIRED' WHERE version=1;
UPDATE dbo.rule_set SET status='PUBLISHED', approval_ref='TRS-2 review 2026-08'  WHERE version=2;
UPDATE dbo.rule_set SET status='RETIRED' WHERE version=2;
UPDATE dbo.rule_set SET status='PUBLISHED', approval_ref='RSR-v3 / SLS 614 review' WHERE version=3;

-- ---------------------------------------------------------------------
-- Step 4 · Messages and guidance
-- ---------------------------------------------------------------------
-- 13 · message_set (all DRAFT first)
INSERT INTO dbo.message_set (version, status, review_ref) VALUES
  (1, 'DRAFT', NULL),
  (2, 'DRAFT', NULL),
  (3, 'DRAFT', NULL),
  (4, 'DRAFT', NULL),
  (5, 'DRAFT', NULL);

-- 14 · message_template (English draft wording; ta/si are placeholders until reviewed)
INSERT INTO dbo.message_template (message_set_version, message_key, language, text) VALUES
  (3, 'GUIDE_PH_HIGH', 'en', 'The water is more alkaline than the drinking-water limit (pH above 8.5). It may taste bitter or soapy. Ask the technician to test again before changing how you use it.'),
  (3, 'GUIDE_PH_HIGH', 'ta', '[TA] approved Tamil text pending for GUIDE_PH_HIGH'),
  (3, 'GUIDE_PH_HIGH', 'si', '[SI] approved Sinhala text pending for GUIDE_PH_HIGH'),
  (3, 'GUIDE_PH_LOW', 'en', 'The water is more acidic than the drinking-water limit (pH below 6.5). It can corrode pipes and metal pots. Ask the technician about a follow-up test.'),
  (3, 'GUIDE_PH_LOW', 'ta', '[TA] approved Tamil text pending for GUIDE_PH_LOW'),
  (3, 'GUIDE_PH_LOW', 'si', '[SI] approved Sinhala text pending for GUIDE_PH_LOW'),
  (3, 'GUIDE_TURBIDITY_HIGH', 'en', 'The water is cloudier than the drinking-water limit. Let it settle and filter it through a clean cloth or filter before boiling, and ask for a lab test.'),
  (3, 'GUIDE_TURBIDITY_HIGH', 'ta', '[TA] approved Tamil text pending for GUIDE_TURBIDITY_HIGH'),
  (3, 'GUIDE_TURBIDITY_HIGH', 'si', '[SI] approved Sinhala text pending for GUIDE_TURBIDITY_HIGH'),
  (3, 'GUIDE_COLOUR_HIGH', 'en', 'The water has more colour than the drinking-water limit. Colour often comes from soil or rust. Filter it, and ask the technician whether a lab test is needed.'),
  (3, 'GUIDE_COLOUR_HIGH', 'ta', '[TA] approved Tamil text pending for GUIDE_COLOUR_HIGH'),
  (3, 'GUIDE_COLOUR_HIGH', 'si', '[SI] approved Sinhala text pending for GUIDE_COLOUR_HIGH'),
  (3, 'GUIDE_TDS_HIGH', 'en', 'The water has more dissolved salts than the drinking-water limit. It may taste salty and leave scale. A lab test for chloride and hardness is recommended.'),
  (3, 'GUIDE_TDS_HIGH', 'ta', '[TA] approved Tamil text pending for GUIDE_TDS_HIGH'),
  (3, 'GUIDE_TDS_HIGH', 'si', '[SI] approved Sinhala text pending for GUIDE_TDS_HIGH'),
  (3, 'GUIDE_HARDNESS_HIGH', 'en', 'The water is harder than the drinking-water limit. This mainly causes scale in kettles and makes soap lather less. It is not usually a health risk on its own.'),
  (3, 'GUIDE_HARDNESS_HIGH', 'ta', '[TA] approved Tamil text pending for GUIDE_HARDNESS_HIGH'),
  (3, 'GUIDE_HARDNESS_HIGH', 'si', '[SI] approved Sinhala text pending for GUIDE_HARDNESS_HIGH'),
  (3, 'SCREEN_EC_HIGH', 'en', 'The water conducts electricity more than our screening level, a sign of dissolved salts. This is not a limit; it means a lab test would tell us more.'),
  (3, 'SCREEN_EC_HIGH', 'ta', '[TA] approved Tamil text pending for SCREEN_EC_HIGH'),
  (3, 'SCREEN_EC_HIGH', 'si', '[SI] approved Sinhala text pending for SCREEN_EC_HIGH'),
  (3, 'LIMITATION_GENERAL', 'en', 'These results cover only the tests listed. They do not show that the water is safe to drink.'),
  (3, 'LIMITATION_GENERAL', 'ta', '[TA] approved Tamil text pending for LIMITATION_GENERAL'),
  (3, 'LIMITATION_GENERAL', 'si', '[SI] approved Sinhala text pending for LIMITATION_GENERAL'),
  (3, 'MEASUREMENT_RETEST', 'en', 'A measurement failed. Please ask the technician to test the water again.'),
  (3, 'MEASUREMENT_RETEST', 'ta', '[TA] approved Tamil text pending for MEASUREMENT_RETEST'),
  (3, 'MEASUREMENT_RETEST', 'si', '[SI] approved Sinhala text pending for MEASUREMENT_RETEST'),
  (3, 'TEST_NEEDED_HARDNESS', 'en', 'Hardness has not been tested yet. A lab test is recommended.'),
  (3, 'TEST_NEEDED_HARDNESS', 'ta', '[TA] approved Tamil text pending for TEST_NEEDED_HARDNESS'),
  (3, 'TEST_NEEDED_HARDNESS', 'si', '[SI] approved Sinhala text pending for TEST_NEEDED_HARDNESS'),
  (3, 'TREAT_FILTRATION_NAME', 'en', 'Settling and filtration'),
  (3, 'TREAT_FILTRATION_NAME', 'ta', '[TA] approved Tamil text pending for TREAT_FILTRATION_NAME'),
  (3, 'TREAT_FILTRATION_NAME', 'si', '[SI] approved Sinhala text pending for TREAT_FILTRATION_NAME'),
  (3, 'TREAT_FILTRATION_LIMITS', 'en', 'Removes cloudiness and some colour. It does not remove germs or dissolved salts.'),
  (3, 'TREAT_FILTRATION_LIMITS', 'ta', '[TA] approved Tamil text pending for TREAT_FILTRATION_LIMITS'),
  (3, 'TREAT_FILTRATION_LIMITS', 'si', '[SI] approved Sinhala text pending for TREAT_FILTRATION_LIMITS'),
  (3, 'TREAT_FILTRATION_UPKEEP', 'en', 'Clean or replace the filter cloth or cartridge regularly.'),
  (3, 'TREAT_FILTRATION_UPKEEP', 'ta', '[TA] approved Tamil text pending for TREAT_FILTRATION_UPKEEP'),
  (3, 'TREAT_FILTRATION_UPKEEP', 'si', '[SI] approved Sinhala text pending for TREAT_FILTRATION_UPKEEP'),
  (3, 'TREAT_IRON_REMOVAL_NAME', 'en', 'Iron removal'),
  (3, 'TREAT_IRON_REMOVAL_NAME', 'ta', '[TA] approved Tamil text pending for TREAT_IRON_REMOVAL_NAME'),
  (3, 'TREAT_IRON_REMOVAL_NAME', 'si', '[SI] approved Sinhala text pending for TREAT_IRON_REMOVAL_NAME'),
  (3, 'TREAT_IRON_REMOVAL_LIMITS', 'en', 'Removes iron. It does not soften the water or remove germs.'),
  (3, 'TREAT_IRON_REMOVAL_LIMITS', 'ta', '[TA] approved Tamil text pending for TREAT_IRON_REMOVAL_LIMITS'),
  (3, 'TREAT_IRON_REMOVAL_LIMITS', 'si', '[SI] approved Sinhala text pending for TREAT_IRON_REMOVAL_LIMITS'),
  (3, 'TREAT_IRON_REMOVAL_UPKEEP', 'en', 'Backwash the filter as the supplier advises.'),
  (3, 'TREAT_IRON_REMOVAL_UPKEEP', 'ta', '[TA] approved Tamil text pending for TREAT_IRON_REMOVAL_UPKEEP'),
  (3, 'TREAT_IRON_REMOVAL_UPKEEP', 'si', '[SI] approved Sinhala text pending for TREAT_IRON_REMOVAL_UPKEEP'),
  (3, 'TREAT_SOFTENING_NAME', 'en', 'Water softening'),
  (3, 'TREAT_SOFTENING_NAME', 'ta', '[TA] approved Tamil text pending for TREAT_SOFTENING_NAME'),
  (3, 'TREAT_SOFTENING_NAME', 'si', '[SI] approved Sinhala text pending for TREAT_SOFTENING_NAME'),
  (3, 'TREAT_SOFTENING_LIMITS', 'en', 'Reduces hardness. It does not reduce total dissolved salts or remove germs.'),
  (3, 'TREAT_SOFTENING_LIMITS', 'ta', '[TA] approved Tamil text pending for TREAT_SOFTENING_LIMITS'),
  (3, 'TREAT_SOFTENING_LIMITS', 'si', '[SI] approved Sinhala text pending for TREAT_SOFTENING_LIMITS'),
  (3, 'TREAT_SOFTENING_UPKEEP', 'en', 'Refill the salt for regeneration.'),
  (3, 'TREAT_SOFTENING_UPKEEP', 'ta', '[TA] approved Tamil text pending for TREAT_SOFTENING_UPKEEP'),
  (3, 'TREAT_SOFTENING_UPKEEP', 'si', '[SI] approved Sinhala text pending for TREAT_SOFTENING_UPKEEP'),
  (3, 'TREAT_RO_NAME', 'en', 'Reverse osmosis'),
  (3, 'TREAT_RO_NAME', 'ta', '[TA] approved Tamil text pending for TREAT_RO_NAME'),
  (3, 'TREAT_RO_NAME', 'si', '[SI] approved Sinhala text pending for TREAT_RO_NAME'),
  (3, 'TREAT_RO_LIMITS', 'en', 'Reduces dissolved salts and hardness. It wastes some water and needs power.'),
  (3, 'TREAT_RO_LIMITS', 'ta', '[TA] approved Tamil text pending for TREAT_RO_LIMITS'),
  (3, 'TREAT_RO_LIMITS', 'si', '[SI] approved Sinhala text pending for TREAT_RO_LIMITS'),
  (3, 'TREAT_RO_UPKEEP', 'en', 'Change the pre-filters and membrane on schedule.'),
  (3, 'TREAT_RO_UPKEEP', 'ta', '[TA] approved Tamil text pending for TREAT_RO_UPKEEP'),
  (3, 'TREAT_RO_UPKEEP', 'si', '[SI] approved Sinhala text pending for TREAT_RO_UPKEEP'),
  (3, 'TREAT_DISINFECTION_NAME', 'en', 'Disinfection'),
  (3, 'TREAT_DISINFECTION_NAME', 'ta', '[TA] approved Tamil text pending for TREAT_DISINFECTION_NAME'),
  (3, 'TREAT_DISINFECTION_NAME', 'si', '[SI] approved Sinhala text pending for TREAT_DISINFECTION_NAME'),
  (3, 'TREAT_DISINFECTION_LIMITS', 'en', 'Kills germs. It does not remove salts, hardness or cloudiness.'),
  (3, 'TREAT_DISINFECTION_LIMITS', 'ta', '[TA] approved Tamil text pending for TREAT_DISINFECTION_LIMITS'),
  (3, 'TREAT_DISINFECTION_LIMITS', 'si', '[SI] approved Sinhala text pending for TREAT_DISINFECTION_LIMITS'),
  (3, 'TREAT_DISINFECTION_UPKEEP', 'en', 'Keep the chlorine dose or UV lamp in service.'),
  (3, 'TREAT_DISINFECTION_UPKEEP', 'ta', '[TA] approved Tamil text pending for TREAT_DISINFECTION_UPKEEP'),
  (3, 'TREAT_DISINFECTION_UPKEEP', 'si', '[SI] approved Sinhala text pending for TREAT_DISINFECTION_UPKEEP'),
  (3, 'TREAT_UV_NEEDS_CLEAR_WATER', 'en', 'UV disinfection only works on clear water.'),
  (3, 'TREAT_UV_NEEDS_CLEAR_WATER', 'ta', '[TA] approved Tamil text pending for TREAT_UV_NEEDS_CLEAR_WATER'),
  (3, 'TREAT_UV_NEEDS_CLEAR_WATER', 'si', '[SI] approved Sinhala text pending for TREAT_UV_NEEDS_CLEAR_WATER'),
  (3, 'CAUTION_BACTERIA_NOT_TESTED', 'en', 'Bacteria have not been tested. This treatment does not make the water safe from germs.'),
  (3, 'CAUTION_BACTERIA_NOT_TESTED', 'ta', '[TA] approved Tamil text pending for CAUTION_BACTERIA_NOT_TESTED'),
  (3, 'CAUTION_BACTERIA_NOT_TESTED', 'si', '[SI] approved Sinhala text pending for CAUTION_BACTERIA_NOT_TESTED'),
  (3, 'WHY_IRON_MN_SOFTENER', 'en', 'Iron and manganese can clog a softener.'),
  (3, 'WHY_IRON_MN_SOFTENER', 'ta', '[TA] approved Tamil text pending for WHY_IRON_MN_SOFTENER'),
  (3, 'WHY_IRON_MN_SOFTENER', 'si', '[SI] approved Sinhala text pending for WHY_IRON_MN_SOFTENER'),
  (3, 'WHY_CHLORIDE_TDS', 'en', 'Chloride shows which salts are high before choosing a treatment.'),
  (3, 'WHY_CHLORIDE_TDS', 'ta', '[TA] approved Tamil text pending for WHY_CHLORIDE_TDS'),
  (3, 'WHY_CHLORIDE_TDS', 'si', '[SI] approved Sinhala text pending for WHY_CHLORIDE_TDS'),
  (3, 'WHY_TDS_LAB', 'en', 'A lab TDS test confirms the robot''s estimate.'),
  (3, 'WHY_TDS_LAB', 'ta', '[TA] approved Tamil text pending for WHY_TDS_LAB'),
  (3, 'WHY_TDS_LAB', 'si', '[SI] approved Sinhala text pending for WHY_TDS_LAB'),
  (3, 'WHY_HARDNESS_LAB', 'en', 'A lab hardness test shows whether softening is needed.'),
  (3, 'WHY_HARDNESS_LAB', 'ta', '[TA] approved Tamil text pending for WHY_HARDNESS_LAB'),
  (3, 'WHY_HARDNESS_LAB', 'si', '[SI] approved Sinhala text pending for WHY_HARDNESS_LAB'),
  (3, 'WHY_TURBIDITY_LAB', 'en', 'A lab turbidity test confirms the robot''s reading.'),
  (3, 'WHY_TURBIDITY_LAB', 'ta', '[TA] approved Tamil text pending for WHY_TURBIDITY_LAB'),
  (3, 'WHY_TURBIDITY_LAB', 'si', '[SI] approved Sinhala text pending for WHY_TURBIDITY_LAB'),
  (3, 'Q_MAINS_POWER', 'en', 'Does your home have mains electricity most of the day?'),
  (3, 'Q_MAINS_POWER', 'ta', '[TA] approved Tamil text pending for Q_MAINS_POWER'),
  (3, 'Q_MAINS_POWER', 'si', '[SI] approved Sinhala text pending for Q_MAINS_POWER'),
  (3, 'Q_BUDGET', 'en', 'Which budget range suits your family?'),
  (3, 'Q_BUDGET', 'ta', '[TA] approved Tamil text pending for Q_BUDGET'),
  (3, 'Q_BUDGET', 'si', '[SI] approved Sinhala text pending for Q_BUDGET'),
  (3, 'Q_HOUSEHOLD_SIZE', 'en', 'How many people drink this water?'),
  (3, 'Q_HOUSEHOLD_SIZE', 'ta', '[TA] approved Tamil text pending for Q_HOUSEHOLD_SIZE'),
  (3, 'Q_HOUSEHOLD_SIZE', 'si', '[SI] approved Sinhala text pending for Q_HOUSEHOLD_SIZE'),
  (3, 'Q_STORAGE_TANK', 'en', 'Do you store water in a tank?'),
  (3, 'Q_STORAGE_TANK', 'ta', '[TA] approved Tamil text pending for Q_STORAGE_TANK'),
  (3, 'Q_STORAGE_TANK', 'si', '[SI] approved Sinhala text pending for Q_STORAGE_TANK'),
  (3, 'Q_MAINTENANCE_TIME', 'en', 'How much time can you give to looking after a treatment unit each week?'),
  (3, 'Q_MAINTENANCE_TIME', 'ta', '[TA] approved Tamil text pending for Q_MAINTENANCE_TIME'),
  (3, 'Q_MAINTENANCE_TIME', 'si', '[SI] approved Sinhala text pending for Q_MAINTENANCE_TIME'),
  (1, 'LIMITATION_GENERAL', 'en', 'These results cover only the tests listed. They do not show that the water is safe to drink.'),
  (2, 'LIMITATION_GENERAL', 'en', 'These results cover only the tests listed. They do not show that the water is safe to drink.');

-- 15 · health_guidance
SET IDENTITY_INSERT dbo.health_guidance ON;
INSERT INTO dbo.health_guidance (guidance_id, message_set_version, finding_code, source_type, intended_use, guidance_key, source_ref_id) VALUES
  (1, 3, 'PH_HIGH', 'ANY', 'DRINKING', 'GUIDE_PH_HIGH', 2),
  (2, 3, 'PH_LOW', 'ANY', 'DRINKING', 'GUIDE_PH_LOW', 2),
  (3, 3, 'TURBIDITY_HIGH', 'ANY', 'DRINKING', 'GUIDE_TURBIDITY_HIGH', 2),
  (4, 3, 'COLOUR_HIGH', 'ANY', 'DRINKING', 'GUIDE_COLOUR_HIGH', 2),
  (5, 3, 'TDS_HIGH', 'ANY', 'DRINKING', 'GUIDE_TDS_HIGH', 2),
  (6, 3, 'HARDNESS_HIGH', 'ANY', 'DRINKING', 'GUIDE_HARDNESS_HIGH', 2),
  (7, 3, 'EC_HIGH', 'ANY', 'DRINKING', 'SCREEN_EC_HIGH', 4);
SET IDENTITY_INSERT dbo.health_guidance OFF;

-- one PUBLISHED set at a time: retire the old set, then publish the next
UPDATE dbo.message_set SET status='PUBLISHED', review_ref='MSG-REV-01' WHERE version=1;
UPDATE dbo.message_set SET status='RETIRED' WHERE version=1;
UPDATE dbo.message_set SET status='PUBLISHED', review_ref='MSG-REV-02' WHERE version=2;
UPDATE dbo.message_set SET status='RETIRED' WHERE version=2;
UPDATE dbo.message_set SET status='PUBLISHED', review_ref='MSG-REV-03 (EN reviewed; TA/SI pending)' WHERE version=3;

-- ---------------------------------------------------------------------
-- Step 5 · Treatment content (Should)
-- ---------------------------------------------------------------------
-- 16 · treatment_set (all DRAFT first)
INSERT INTO dbo.treatment_set (version, status, approval_ref, review_ref, effective_from) VALUES
  (1, 'DRAFT', NULL, NULL, '2026-10-01'),
  (2, 'DRAFT', NULL, NULL, '2026-11-15'),
  (3, 'DRAFT', NULL, NULL, NULL),
  (4, 'DRAFT', NULL, NULL, NULL),
  (5, 'DRAFT', NULL, NULL, NULL);

-- 17 · treatment_technology (set 2 = current; install order: filtration first, disinfection last)
SET IDENTITY_INSERT dbo.treatment_technology ON;
INSERT INTO dbo.treatment_technology (technology_id, treatment_set_version, category, install_order, needs_power, upkeep_level, name_key, limitation_key, upkeep_key) VALUES
  (1, 1, 'FILTRATION', 1, 0, 'LOW', 'TREAT_FILTRATION_NAME', 'TREAT_FILTRATION_LIMITS', 'TREAT_FILTRATION_UPKEEP'),
  (2, 1, 'DISINFECTION', 2, 0, 'LOW', 'TREAT_DISINFECTION_NAME', 'TREAT_DISINFECTION_LIMITS', 'TREAT_DISINFECTION_UPKEEP'),
  (3, 2, 'FILTRATION', 1, 0, 'LOW', 'TREAT_FILTRATION_NAME', 'TREAT_FILTRATION_LIMITS', 'TREAT_FILTRATION_UPKEEP'),
  (4, 2, 'IRON_REMOVAL', 2, 0, 'MEDIUM', 'TREAT_IRON_REMOVAL_NAME', 'TREAT_IRON_REMOVAL_LIMITS', 'TREAT_IRON_REMOVAL_UPKEEP'),
  (5, 2, 'SOFTENING', 3, 0, 'MEDIUM', 'TREAT_SOFTENING_NAME', 'TREAT_SOFTENING_LIMITS', 'TREAT_SOFTENING_UPKEEP'),
  (6, 2, 'REVERSE_OSMOSIS', 4, 1, 'HIGH', 'TREAT_RO_NAME', 'TREAT_RO_LIMITS', 'TREAT_RO_UPKEEP'),
  (7, 2, 'DISINFECTION', 5, 0, 'LOW', 'TREAT_DISINFECTION_NAME', 'TREAT_DISINFECTION_LIMITS', 'TREAT_DISINFECTION_UPKEEP');
SET IDENTITY_INSERT dbo.treatment_technology OFF;

-- 18 · treatment_capability
INSERT INTO dbo.treatment_capability (technology_id, parameter, effect, prerequisite_key, source_ref_id) VALUES
  (1, 'TURBIDITY', 'REDUCES', NULL, 2),
  (2, 'TURBIDITY', 'NO_EFFECT', 'TREAT_UV_NEEDS_CLEAR_WATER', 2),
  (3, 'TURBIDITY', 'REDUCES', NULL, 2),
  (3, 'COLOUR', 'REDUCES', NULL, 2),
  (4, 'IRON', 'REDUCES', NULL, 2),
  (5, 'HARDNESS', 'REDUCES', NULL, 2),
  (5, 'TDS', 'NO_EFFECT', NULL, 2),
  (6, 'TDS', 'REDUCES', NULL, 2),
  (6, 'HARDNESS', 'REDUCES', NULL, 2),
  (6, 'EC', 'REDUCES', NULL, 2),
  (7, 'E_COLI', 'REMOVES', NULL, 2),
  (7, 'TURBIDITY', 'NO_EFFECT', 'TREAT_UV_NEEDS_CLEAR_WATER', 2);

-- 19 · recommendation_rule (rule 7 has no technology: confirm-first only)
SET IDENTITY_INSERT dbo.recommendation_rule ON;
INSERT INTO dbo.recommendation_rule (rule_id, treatment_set_version, finding_code, source_type, intended_use, min_evidence, technology_id, [rank], source_ref_id) VALUES
  (1, 1, 'TURBIDITY_HIGH', 'ANY', 'DRINKING', 'DEVICE_VALID', 1, 1, 5),
  (2, 2, 'TURBIDITY_HIGH', 'ANY', 'DRINKING', 'DEVICE_VALID', 3, 1, 5),
  (3, 2, 'COLOUR_HIGH', 'ANY', 'DRINKING', 'DEVICE_VALID', 3, 1, 5),
  (4, 2, 'HARDNESS_HIGH', 'WELL', 'DRINKING', 'LAB_VERIFIED', 5, 2, 5),
  (5, 2, 'TDS_HIGH', 'WELL', 'DRINKING', 'LAB_VERIFIED', 6, 1, 5),
  (6, 2, 'HARDNESS_HIGH', 'WELL', 'DRINKING', 'LAB_VERIFIED', 6, 1, 5),
  (7, 2, 'EC_HIGH', 'WELL', 'DRINKING', 'LAB_VERIFIED', NULL, 3, 4);
SET IDENTITY_INSERT dbo.recommendation_rule OFF;

-- 20 · recommendation_rule_test
INSERT INTO dbo.recommendation_rule_test (rule_id, parameter, test_role, reason_key) VALUES
  (1, 'TURBIDITY', 'PRE_PURCHASE', 'WHY_TURBIDITY_LAB'),
  (2, 'TURBIDITY', 'PRE_PURCHASE', 'WHY_TURBIDITY_LAB'),
  (4, 'IRON', 'PRE_PURCHASE', 'WHY_IRON_MN_SOFTENER'),
  (4, 'MANGANESE', 'PRE_PURCHASE', 'WHY_IRON_MN_SOFTENER'),
  (5, 'TDS', 'CONFIRM_FIRST', 'WHY_TDS_LAB'),
  (5, 'CHLORIDE', 'CONFIRM_FIRST', 'WHY_CHLORIDE_TDS'),
  (6, 'TDS', 'CONFIRM_FIRST', 'WHY_TDS_LAB'),
  (7, 'TDS', 'CONFIRM_FIRST', 'WHY_TDS_LAB'),
  (7, 'CHLORIDE', 'CONFIRM_FIRST', 'WHY_CHLORIDE_TDS'),
  (7, 'HARDNESS', 'CONFIRM_FIRST', 'WHY_HARDNESS_LAB');

-- 21 · treatment_question
INSERT INTO dbo.treatment_question (treatment_set_version, question_key, answer_type, options, use_for) VALUES
  (2, 'Q_MAINS_POWER', 'YES_NO', NULL, 'FILTER'),
  (2, 'Q_BUDGET', 'CHOICE', '["LOW", "MEDIUM", "HIGH"]', 'ORDER'),
  (2, 'Q_HOUSEHOLD_SIZE', 'CHOICE', '["1_3", "4_6", "7_PLUS"]', 'ORDER'),
  (2, 'Q_STORAGE_TANK', 'YES_NO', NULL, 'FILTER'),
  (2, 'Q_MAINTENANCE_TIME', 'CHOICE', '["UNDER_30_MIN", "30_60_MIN", "OVER_1_HOUR"]', 'ORDER'),
  (1, 'Q_MAINS_POWER', 'YES_NO', NULL, 'FILTER');

-- one PUBLISHED set at a time: retire the old set, then publish the next
UPDATE dbo.treatment_set SET status='PUBLISHED', approval_ref='D12 pilot', review_ref='TRT-REV-01' WHERE version=1;
UPDATE dbo.treatment_set SET status='RETIRED' WHERE version=1;
UPDATE dbo.treatment_set SET status='PUBLISHED', approval_ref='D12 (draft categories)', review_ref='TRT-REV-02' WHERE version=2;

-- ---------------------------------------------------------------------
-- Step 6 · Packages
-- ---------------------------------------------------------------------
-- 22 · rule_package (1-3 withdrawn; 4 and 5 current. Signatures are dummy text)
SET IDENTITY_INSERT dbo.rule_package ON;
INSERT INTO dbo.rule_package (package_id, rule_set_version, message_set_version, treatment_set_version, sha256, signature, issued_at, expires_at, revoked) VALUES
  (1, 1, 1, NULL, '3d7b91c2dd3273400f26d21a492fcdfdc3dde228cd5627247dfef745ce717755', CAST('sample-sig-1' AS VARBINARY(256)), '2026-08-01 02:30:00', '2027-02-01 02:30:00', 1),
  (2, 2, 2, 1, 'b8d93ea950c47e13c218256688b8247c44d8b77b103891690fb54b0f9c88dc8f', CAST('sample-sig-2' AS VARBINARY(256)), '2026-09-01 02:30:00', '2027-03-01 02:30:00', 1),
  (3, 3, 3, 2, '7919eb1ab043dc4166d9f1e048e48368df4687124566b24d11d75a63ab3042e0', CAST('sample-sig-3' AS VARBINARY(256)), '2026-11-01 02:30:00', '2027-05-01 02:30:00', 1),
  (4, 3, 3, 2, '77cb7a05b0e79be4505343d29bc78db32c70e9db2b0ee5573af54e4223e8b233', CAST('sample-sig-4' AS VARBINARY(256)), '2026-11-03 02:30:00', '2027-05-03 02:30:00', 0),
  (5, 3, 3, 2, '5e02660993f545ed9cb897024e20b18b719a3517f75e31fdd94953f29a207486', CAST('sample-sig-5' AS VARBINARY(256)), '2026-11-20 02:30:00', '2027-05-20 02:30:00', 0);
SET IDENTITY_INSERT dbo.rule_package OFF;

-- 23 · device_package
INSERT INTO dbo.device_package (device_id, package_id, installed_at) VALUES
  ('SWI-D1-0001', 4, '2026-11-04 03:30:00'),
  ('SWI-D1-0002', 4, '2026-11-04 05:30:00'),
  ('SWI-D1-0003', 4, '2026-11-05 04:30:00'),
  ('SWI-D1-0004', 4, '2026-11-05 08:30:00'),
  ('SWI-D1-0005', 4, '2026-11-06 03:30:00'),
  ('SWI-D1-0001', 5, '2026-11-21 03:30:00');

-- ---------------------------------------------------------------------
-- Step 7 · Tests and lab
-- ---------------------------------------------------------------------
-- 24 · test (8 tests; WT-1007 was uploaded a day late from offline storage)
INSERT INTO dbo.test (test_id, device_id, water_source_id, source_type, intended_use, language, device_time, received_at, offline, content_hash, claim_code_verifier, claim_expires_at, claimed_at) VALUES
  ('WT-1001', 'SWI-D1-0001', 1, 'WELL', 'DRINKING', 'ta', '2026-11-10 03:50:00', '2026-11-10 03:53:00', 0, '35278a1ca72e5bb3fe3342c98498dbaac63e643a47ae386479d49c63dbf0d2a6', 'f09806ea5f3ac653c1eae8a9f07d2d6696e478acea51409abfb289a0138e7cb9', '2026-11-17 03:50:00', NULL),
  ('WT-1002', 'SWI-D1-0002', 2, 'WELL', 'DRINKING', 'ta', '2026-11-10 06:10:00', '2026-11-10 06:13:00', 0, '6dcb84229b4e46df866c321268d3457c0178a3493d61710bfd7e4afb10d94a03', '02f1040a369798df544e40198ee17d2ae53e81d9c4a2609a2d945169ec926a2f', '2026-11-17 06:10:00', NULL),
  ('WT-1003', 'SWI-D1-0003', 3, 'TAP', 'DRINKING', 'ta', '2026-11-11 02:45:00', '2026-11-11 02:48:00', 0, 'a61ab3cce9d1a4c0c8f72ed4465968dd510aa273fa048f346992250abad8a3dc', '7caef94dfa4e6553b410d684cd5af385c81928c32a8c030508454bb99918dc07', '2026-11-18 02:45:00', NULL),
  ('WT-1004', 'SWI-D1-0004', 4, 'WELL', 'DRINKING', 'ta', '2026-11-11 10:00:00', '2026-11-11 10:03:00', 0, '5f83c163adc80d19856175443e85fb953eaf8f127be0189fc2d33e5885cf2d3c', 'a3e3ffc1a7336780943d9629a95c840515ba7263454ac422fa176893851e1dff', '2026-11-18 10:00:00', NULL),
  ('WT-1005', 'SWI-D1-0005', 5, 'WELL', 'DRINKING', 'en', '2026-11-12 04:30:00', '2026-11-12 04:33:00', 0, '41248183000b0fe0af2c2477333deaeb514b0d0bc3076372dd00af57e79572c3', 'c961776a427f4afbce0ae84e76236d388e8ea5caf9b9a2cc564d3c3d11a49436', '2026-11-19 04:30:00', NULL),
  ('WT-1006', 'SWI-D1-0001', 6, 'WELL', 'DRINKING', 'ta', '2026-11-13 04:15:00', '2026-11-13 04:18:00', 0, 'd3356bcd831f27f84d3ca89908f728f62584ee43c08afdbc7c03c2294c4db3e6', '1a94b31f471eea9c4d58bf0d3cc597e3f35ae56b92bc4e405acf3b505f3a0e29', '2026-11-20 04:15:00', NULL),
  ('WT-1007', 'SWI-D1-0002', 7, 'WELL', 'DRINKING', 'ta', '2026-11-14 10:50:00', '2026-11-15 12:50:00', 1, '1e42e5c197cfecfb02e7cbf620a3e61686b558e6991cb6175aa26da654274adc', '928ba090e7bafa9cc0dc97f8b62676ff0396617c6a5311f8fedfbaa37c85333f', '2026-11-21 10:50:00', NULL),
  ('WT-1008', 'SWI-D1-0003', 3, 'TAP', 'DRINKING', 'ta', '2026-11-15 03:20:00', '2026-11-15 03:23:00', 0, 'edbdf0880f22b0c135338a5dd366784fb25e379cbf74d6717b6779e561d36760', 'a37865036491766fd25bab857183b30bd3c9e9f3ebe66c72cf4c988611083e43', '2026-11-22 03:20:00', NULL);

UPDATE dbo.test SET claimed_at='2026-11-10 04:35:00' WHERE test_id='WT-1001';

UPDATE dbo.test SET claimed_at='2026-11-11 03:30:00' WHERE test_id='WT-1003';

UPDATE dbo.test SET claimed_at='2026-11-11 10:40:00' WHERE test_id='WT-1004';

UPDATE dbo.test SET claimed_at='2026-11-12 05:00:00' WHERE test_id='WT-1005';

UPDATE dbo.test SET claimed_at='2026-11-15 04:00:00' WHERE test_id='WT-1008';

-- 25 · measurement: 5 robot readings per test. TDS = EC x 0.65 is a DRAFT factor, recorded as DERIVED from that test's EC reading.
-- No robot colour readings: the colorimetric module is still PLANNED, so colour comes from the lab.
-- WT-1005's pH probe failed its self-check: value NULL, valid = 0.
SET IDENTITY_INSERT dbo.measurement ON;
INSERT INTO dbo.measurement (measurement_id, test_id, parameter, value, unit, measurement_method, probe_id, calibration_id, derived_from_measurement_id, derivation_version, valid, temp_c) VALUES
  (1, 'WT-1001', 'PH', 7.2, 'pH', 'DIRECT', 1, 1, NULL, NULL, 1, 28.6),
  (2, 'WT-1001', 'TURBIDITY', 0.8, 'NTU', 'DIRECT', 3, 3, NULL, NULL, 1, 28.6),
  (3, 'WT-1001', 'EC', 620, N'µS/cm', 'DIRECT', 2, 2, NULL, NULL, 1, 28.6),
  (4, 'WT-1001', 'TDS', 403, 'mg/L', 'DERIVED', 2, NULL, 3, 'EC_TDS_K0.65_DRAFT', 1, 28.6),
  (5, 'WT-1001', 'TEMPERATURE', 28.6, N'°C', 'DIRECT', 4, NULL, NULL, NULL, 1, NULL),
  (6, 'WT-1002', 'PH', 7.9, 'pH', 'DIRECT', 6, 4, NULL, NULL, 1, 29.1),
  (7, 'WT-1002', 'TURBIDITY', 1.2, 'NTU', 'DIRECT', 8, NULL, NULL, NULL, 1, 29.1),
  (8, 'WT-1002', 'EC', 1850, N'µS/cm', 'DIRECT', 7, 5, NULL, NULL, 1, 29.1),
  (9, 'WT-1002', 'TDS', 1202, 'mg/L', 'DERIVED', 7, NULL, 8, 'EC_TDS_K0.65_DRAFT', 1, 29.1),
  (10, 'WT-1002', 'TEMPERATURE', 29.1, N'°C', 'DIRECT', 9, NULL, NULL, NULL, 1, NULL),
  (11, 'WT-1003', 'PH', 8.9, 'pH', 'DIRECT', 10, 6, NULL, NULL, 1, 27.8),
  (12, 'WT-1003', 'TURBIDITY', 0.5, 'NTU', 'DIRECT', 12, NULL, NULL, NULL, 1, 27.8),
  (13, 'WT-1003', 'EC', 410, N'µS/cm', 'DIRECT', 11, 7, NULL, NULL, 1, 27.8),
  (14, 'WT-1003', 'TDS', 266, 'mg/L', 'DERIVED', 11, NULL, 13, 'EC_TDS_K0.65_DRAFT', 1, 27.8),
  (15, 'WT-1003', 'TEMPERATURE', 27.8, N'°C', 'DIRECT', 13, NULL, NULL, NULL, 1, NULL),
  (16, 'WT-1004', 'PH', 7.0, 'pH', 'DIRECT', 14, 8, NULL, NULL, 1, 28.9),
  (17, 'WT-1004', 'TURBIDITY', 6.5, 'NTU', 'DIRECT', 16, 9, NULL, NULL, 1, 28.9),
  (18, 'WT-1004', 'EC', 540, N'µS/cm', 'DIRECT', 15, NULL, NULL, NULL, 1, 28.9),
  (19, 'WT-1004', 'TDS', 351, 'mg/L', 'DERIVED', 15, NULL, 18, 'EC_TDS_K0.65_DRAFT', 1, 28.9),
  (20, 'WT-1004', 'TEMPERATURE', 28.9, N'°C', 'DIRECT', 17, NULL, NULL, NULL, 1, NULL),
  (21, 'WT-1005', 'PH', NULL, 'pH', 'DIRECT', 18, 10, NULL, NULL, 0, 29.4),
  (22, 'WT-1005', 'TURBIDITY', 1.0, 'NTU', 'DIRECT', 20, NULL, NULL, NULL, 1, 29.4),
  (23, 'WT-1005', 'EC', 700, N'µS/cm', 'DIRECT', 19, NULL, NULL, NULL, 1, 29.4),
  (24, 'WT-1005', 'TDS', 455, 'mg/L', 'DERIVED', 19, NULL, 23, 'EC_TDS_K0.65_DRAFT', 1, 29.4),
  (25, 'WT-1005', 'TEMPERATURE', 29.4, N'°C', 'DIRECT', 21, NULL, NULL, NULL, 1, NULL),
  (26, 'WT-1006', 'PH', 6.1, 'pH', 'DIRECT', 1, 1, NULL, NULL, 1, 28.2),
  (27, 'WT-1006', 'TURBIDITY', 1.1, 'NTU', 'DIRECT', 3, 3, NULL, NULL, 1, 28.2),
  (28, 'WT-1006', 'EC', 480, N'µS/cm', 'DIRECT', 2, 2, NULL, NULL, 1, 28.2),
  (29, 'WT-1006', 'TDS', 312, 'mg/L', 'DERIVED', 2, NULL, 28, 'EC_TDS_K0.65_DRAFT', 1, 28.2),
  (30, 'WT-1006', 'TEMPERATURE', 28.2, N'°C', 'DIRECT', 4, NULL, NULL, NULL, 1, NULL),
  (31, 'WT-1007', 'PH', 7.6, 'pH', 'DIRECT', 6, 4, NULL, NULL, 1, 30.2),
  (32, 'WT-1007', 'TURBIDITY', 1.8, 'NTU', 'DIRECT', 8, NULL, NULL, NULL, 1, 30.2),
  (33, 'WT-1007', 'EC', 2400, N'µS/cm', 'DIRECT', 7, 5, NULL, NULL, 1, 30.2),
  (34, 'WT-1007', 'TDS', 1560, 'mg/L', 'DERIVED', 7, NULL, 33, 'EC_TDS_K0.65_DRAFT', 1, 30.2),
  (35, 'WT-1007', 'TEMPERATURE', 30.2, N'°C', 'DIRECT', 9, NULL, NULL, NULL, 1, NULL),
  (36, 'WT-1008', 'PH', 7.4, 'pH', 'DIRECT', 10, 6, NULL, NULL, 1, 27.5),
  (37, 'WT-1008', 'TURBIDITY', 0.4, 'NTU', 'DIRECT', 12, NULL, NULL, NULL, 1, 27.5),
  (38, 'WT-1008', 'EC', 380, N'µS/cm', 'DIRECT', 11, 7, NULL, NULL, 1, 27.5),
  (39, 'WT-1008', 'TDS', 247, 'mg/L', 'DERIVED', 11, NULL, 38, 'EC_TDS_K0.65_DRAFT', 1, 27.5),
  (40, 'WT-1008', 'TEMPERATURE', 27.5, N'°C', 'DIRECT', 13, NULL, NULL, NULL, 1, NULL);
SET IDENTITY_INSERT dbo.measurement OFF;

-- 26 · lab_sample
INSERT INTO dbo.lab_sample (sample_label, test_id, collected_by, collected_at) VALUES
  ('LS-0001', 'WT-1001', 1, '2026-11-10 04:00:00'),
  ('LS-0002', 'WT-1002', 1, '2026-11-10 06:20:00'),
  ('LS-0003', 'WT-1004', 1, '2026-11-11 10:10:00'),
  ('LS-0004', 'WT-1006', 1, '2026-11-13 04:30:00'),
  ('LS-0005', 'WT-1007', 2, '2026-11-14 11:00:00');

-- 27 · lab_result: every result starts as SUBMITTED
SET IDENTITY_INSERT dbo.lab_result ON;
INSERT INTO dbo.lab_result (lab_result_id, sample_label, parameter, value, not_detected, detection_limit, unit, method, lab_name, report_ref, submitted_by) VALUES
  (1, 'LS-0001', 'HARDNESS', 210, NULL, 2, 'mg/L as CaCO3', 'APHA 2340-C (EDTA titration)', 'Jaffna regional lab', 'JL-2026-1101', 1),
  (2, 'LS-0002', 'HARDNESS', 380, NULL, 2, 'mg/L as CaCO3', 'APHA 2340-C (EDTA titration)', 'Jaffna regional lab', 'JL-2026-1102', 1),
  (3, 'LS-0002', 'TDS', 1120, NULL, 10, 'mg/L', 'APHA 2540-C (gravimetric)', 'Jaffna regional lab', 'JL-2026-1103', 1),
  (4, 'LS-0003', 'HARDNESS', 1.9, NULL, 0.02, 'mmol/L', 'APHA 2340-C (EDTA titration)', 'Jaffna regional lab', 'JL-2026-1104', 1),
  (6, 'LS-0004', 'HARDNESS', 260, NULL, 2, 'mg/L as CaCO3', 'APHA 2340-C (EDTA titration)', 'Jaffna regional lab', 'JL-2026-1106', 1),
  (7, 'LS-0005', 'HARDNESS', 520, NULL, 2, 'mg/L as CaCO3', 'APHA 2340-C (EDTA titration)', 'Jaffna regional lab', 'JL-2026-1107', 2),
  (8, 'LS-0005', 'TDS', 1480, NULL, 10, 'mg/L', 'APHA 2540-C (gravimetric)', 'Jaffna regional lab', 'JL-2026-1108', 2),
  (9, 'LS-0001', 'COLOUR', 5, NULL, 1, 'Hazen', 'APHA 2120 B (visual comparison)', 'Jaffna regional lab', 'JL-2026-1109', 1),
  (10, 'LS-0003', 'COLOUR', 25, NULL, 1, 'Hazen', 'APHA 2120 B (visual comparison)', 'Jaffna regional lab', 'JL-2026-1110', 1);
SET IDENTITY_INSERT dbo.lab_result OFF;

-- the workflow moves forward one step at a time (trigger-enforced)
UPDATE dbo.lab_result SET state='VALIDATING' WHERE lab_result_id=1;

UPDATE dbo.lab_result SET state='PENDING_REVIEW' WHERE lab_result_id=1;

UPDATE dbo.lab_result SET state='VERIFIED', verified_by=3, verified_at='2026-11-12 04:30:00' WHERE lab_result_id=1;

UPDATE dbo.lab_result SET state='VALIDATING' WHERE lab_result_id=9;

UPDATE dbo.lab_result SET state='PENDING_REVIEW' WHERE lab_result_id=9;

UPDATE dbo.lab_result SET state='VERIFIED', verified_by=3, verified_at='2026-11-12 04:35:00' WHERE lab_result_id=9;

UPDATE dbo.lab_result SET state='VALIDATING' WHERE lab_result_id=10;

UPDATE dbo.lab_result SET state='PENDING_REVIEW' WHERE lab_result_id=10;

UPDATE dbo.lab_result SET state='VERIFIED', verified_by=4, verified_at='2026-11-13 03:20:00' WHERE lab_result_id=10;

UPDATE dbo.lab_result SET state='VALIDATING' WHERE lab_result_id=2;

UPDATE dbo.lab_result SET state='PENDING_REVIEW' WHERE lab_result_id=2;

UPDATE dbo.lab_result SET state='VERIFIED', verified_by=3, verified_at='2026-11-12 05:30:00' WHERE lab_result_id=2;

UPDATE dbo.lab_result SET state='VALIDATING' WHERE lab_result_id=3;

UPDATE dbo.lab_result SET state='PENDING_REVIEW' WHERE lab_result_id=3;

UPDATE dbo.lab_result SET state='VERIFIED', verified_by=4, verified_at='2026-11-12 05:50:00' WHERE lab_result_id=3;

UPDATE dbo.lab_result SET state='VALIDATING' WHERE lab_result_id=4;

UPDATE dbo.lab_result SET state='PENDING_REVIEW' WHERE lab_result_id=4;

UPDATE dbo.lab_result SET state='RETURNED', review_note='Hardness entered in mmol/L; enter mg/L as CaCO3', is_current=0 WHERE lab_result_id=4;

-- correction: version 2 replaces the returned version 1
SET IDENTITY_INSERT dbo.lab_result ON;
INSERT INTO dbo.lab_result (lab_result_id, sample_label, parameter, value, not_detected, detection_limit, unit, method, lab_name, report_ref, submitted_by, version, supersedes_id, correction_reason) VALUES
  (5, 'LS-0003', 'HARDNESS', 190, NULL, 2, 'mg/L as CaCO3', 'APHA 2340-C (EDTA titration)', 'Jaffna regional lab', 'JL-2026-1104', 1, 2, 4, 'Unit corrected: 1.9 mmol/L = 190 mg/L as CaCO3');
SET IDENTITY_INSERT dbo.lab_result OFF;

UPDATE dbo.lab_result SET state='VALIDATING' WHERE lab_result_id=5;

UPDATE dbo.lab_result SET state='PENDING_REVIEW' WHERE lab_result_id=5;

UPDATE dbo.lab_result SET state='VERIFIED', verified_by=4, verified_at='2026-11-13 03:30:00' WHERE lab_result_id=5;

UPDATE dbo.lab_result SET state='VALIDATING' WHERE lab_result_id=6;

UPDATE dbo.lab_result SET state='PENDING_REVIEW' WHERE lab_result_id=6;

-- result 7 stays SUBMITTED; result 8 is still VALIDATING
UPDATE dbo.lab_result SET state='VALIDATING' WHERE lab_result_id=8;

-- ---------------------------------------------------------------------
-- Step 8 · Ownership
-- ---------------------------------------------------------------------
-- 28 · household_test
SET IDENTITY_INSERT dbo.household_test ON;
INSERT INTO dbo.household_test (household_test_id, household_id, test_id, method, linked_by, linked_at) VALUES
  (1, 1, 'WT-1001', 'CLAIM', NULL, '2026-11-10 04:35:00'),
  (2, 2, 'WT-1002', 'IN_PERSON', 1, '2026-11-10 06:30:00'),
  (3, 3, 'WT-1003', 'CLAIM', NULL, '2026-11-11 03:30:00'),
  (4, 4, 'WT-1005', 'CLAIM', NULL, '2026-11-11 10:40:00'),
  (5, 4, 'WT-1004', 'IN_PERSON', 1, '2026-11-11 11:00:00'),
  (6, 5, 'WT-1005', 'IN_PERSON', 2, '2026-11-12 05:00:00'),
  (7, 1, 'WT-1006', 'IN_PERSON', 1, '2026-11-13 04:35:00'),
  (8, 3, 'WT-1008', 'CLAIM', NULL, '2026-11-15 04:00:00');
SET IDENTITY_INSERT dbo.household_test OFF;

-- link 4 was a mistake (Kopay family claimed the Kilinochchi test): unlink, never delete
UPDATE dbo.household_test SET unlinked_at='2026-11-12 04:55:00', unlink_reason='Claimed by the wrong family' WHERE household_test_id=4;

-- ---------------------------------------------------------------------
-- Step 9 · Assessments
-- ---------------------------------------------------------------------
-- 29 · assessment (DEVICE = robot's own check, SERVER = official check, REASSESSMENT = after a verified lab result)
SET IDENTITY_INSERT dbo.assessment ON;
INSERT INTO dbo.assessment (assessment_id, test_id, kind, assessed, result_state, rule_set_version, message_set_version, treatment_set_version, supersedes_id, created_at) VALUES
  (1, 'WT-1001', 'DEVICE', 1, 'LIMITED_SCREENING', 3, 3, NULL, NULL, '2026-11-10 03:51:00'),
  (2, 'WT-1001', 'SERVER', 1, 'LIMITED_SCREENING', 3, 3, 2, NULL, '2026-11-10 03:54:00'),
  (3, 'WT-1002', 'DEVICE', 1, 'OUTSIDE_LIMIT', 3, 3, NULL, NULL, '2026-11-10 06:11:00'),
  (4, 'WT-1002', 'SERVER', 1, 'OUTSIDE_LIMIT', 3, 3, 2, NULL, '2026-11-10 06:14:00'),
  (5, 'WT-1003', 'SERVER', 1, 'OUTSIDE_LIMIT', 3, 3, 2, NULL, '2026-11-11 02:49:00'),
  (6, 'WT-1004', 'SERVER', 1, 'OUTSIDE_LIMIT', 3, 3, 2, NULL, '2026-11-11 10:04:00'),
  (7, 'WT-1005', 'SERVER', 1, 'MEASUREMENT_FAILED', 3, 3, 2, NULL, '2026-11-12 04:34:00'),
  (8, 'WT-1006', 'SERVER', 1, 'OUTSIDE_LIMIT', 3, 3, 2, NULL, '2026-11-13 04:19:00'),
  (9, 'WT-1007', 'SERVER', 1, 'OUTSIDE_LIMIT', 3, 3, 2, NULL, '2026-11-15 12:55:00'),
  (10, 'WT-1008', 'SERVER', 1, 'LIMITED_SCREENING', 3, 3, 2, NULL, '2026-11-15 03:24:00'),
  (11, 'WT-1001', 'REASSESSMENT', 1, 'ALL_EVALUATED_TESTS_WITHIN_LIMITS', 3, 3, 2, 2, '2026-11-12 04:36:00'),
  (12, 'WT-1002', 'REASSESSMENT', 1, 'OUTSIDE_LIMIT', 3, 3, 2, 4, '2026-11-12 05:51:00'),
  (13, 'WT-1004', 'REASSESSMENT', 1, 'OUTSIDE_LIMIT', 3, 3, 2, 6, '2026-11-13 03:31:00');
SET IDENTITY_INSERT dbo.assessment OFF;

-- 30 · assessment_input (every valid reading used, plus VERIFIED lab results only)
SET IDENTITY_INSERT dbo.assessment_input ON;
INSERT INTO dbo.assessment_input (assessment_input_id, assessment_id, evidence_type, measurement_id, lab_result_id) VALUES
  (1, 1, 'MEASUREMENT', 1, NULL),
  (2, 1, 'MEASUREMENT', 2, NULL),
  (3, 1, 'MEASUREMENT', 3, NULL),
  (4, 1, 'MEASUREMENT', 4, NULL),
  (5, 1, 'MEASUREMENT', 5, NULL),
  (6, 2, 'MEASUREMENT', 1, NULL),
  (7, 2, 'MEASUREMENT', 2, NULL),
  (8, 2, 'MEASUREMENT', 3, NULL),
  (9, 2, 'MEASUREMENT', 4, NULL),
  (10, 2, 'MEASUREMENT', 5, NULL),
  (11, 3, 'MEASUREMENT', 6, NULL),
  (12, 3, 'MEASUREMENT', 7, NULL),
  (13, 3, 'MEASUREMENT', 8, NULL),
  (14, 3, 'MEASUREMENT', 9, NULL),
  (15, 3, 'MEASUREMENT', 10, NULL),
  (16, 4, 'MEASUREMENT', 6, NULL),
  (17, 4, 'MEASUREMENT', 7, NULL),
  (18, 4, 'MEASUREMENT', 8, NULL),
  (19, 4, 'MEASUREMENT', 9, NULL),
  (20, 4, 'MEASUREMENT', 10, NULL),
  (21, 5, 'MEASUREMENT', 11, NULL),
  (22, 5, 'MEASUREMENT', 12, NULL),
  (23, 5, 'MEASUREMENT', 13, NULL),
  (24, 5, 'MEASUREMENT', 14, NULL),
  (25, 5, 'MEASUREMENT', 15, NULL),
  (26, 6, 'MEASUREMENT', 16, NULL),
  (27, 6, 'MEASUREMENT', 17, NULL),
  (28, 6, 'MEASUREMENT', 18, NULL),
  (29, 6, 'MEASUREMENT', 19, NULL),
  (30, 6, 'MEASUREMENT', 20, NULL),
  (31, 7, 'MEASUREMENT', 22, NULL),
  (32, 7, 'MEASUREMENT', 23, NULL),
  (33, 7, 'MEASUREMENT', 24, NULL),
  (34, 7, 'MEASUREMENT', 25, NULL),
  (35, 8, 'MEASUREMENT', 26, NULL),
  (36, 8, 'MEASUREMENT', 27, NULL),
  (37, 8, 'MEASUREMENT', 28, NULL),
  (38, 8, 'MEASUREMENT', 29, NULL),
  (39, 8, 'MEASUREMENT', 30, NULL),
  (40, 9, 'MEASUREMENT', 31, NULL),
  (41, 9, 'MEASUREMENT', 32, NULL),
  (42, 9, 'MEASUREMENT', 33, NULL),
  (43, 9, 'MEASUREMENT', 34, NULL),
  (44, 9, 'MEASUREMENT', 35, NULL),
  (45, 10, 'MEASUREMENT', 36, NULL),
  (46, 10, 'MEASUREMENT', 37, NULL),
  (47, 10, 'MEASUREMENT', 38, NULL),
  (48, 10, 'MEASUREMENT', 39, NULL),
  (49, 10, 'MEASUREMENT', 40, NULL),
  (50, 11, 'MEASUREMENT', 1, NULL),
  (51, 11, 'MEASUREMENT', 2, NULL),
  (52, 11, 'MEASUREMENT', 3, NULL),
  (53, 11, 'MEASUREMENT', 4, NULL),
  (54, 11, 'MEASUREMENT', 5, NULL),
  (55, 11, 'LAB_RESULT', NULL, 1),
  (56, 11, 'LAB_RESULT', NULL, 9),
  (57, 12, 'MEASUREMENT', 6, NULL),
  (58, 12, 'MEASUREMENT', 7, NULL),
  (59, 12, 'MEASUREMENT', 8, NULL),
  (60, 12, 'MEASUREMENT', 9, NULL),
  (61, 12, 'MEASUREMENT', 10, NULL),
  (62, 12, 'LAB_RESULT', NULL, 2),
  (63, 12, 'LAB_RESULT', NULL, 3),
  (64, 13, 'MEASUREMENT', 16, NULL),
  (65, 13, 'MEASUREMENT', 17, NULL),
  (66, 13, 'MEASUREMENT', 18, NULL),
  (67, 13, 'MEASUREMENT', 19, NULL),
  (68, 13, 'MEASUREMENT', 20, NULL),
  (69, 13, 'LAB_RESULT', NULL, 5),
  (70, 13, 'LAB_RESULT', NULL, 10);
SET IDENTITY_INSERT dbo.assessment_input OFF;

-- 31 · finding
INSERT INTO dbo.finding (assessment_id, finding_code, rule_limit_id, finding_type, parameter, observed_value, limit_value, evidence_status, evidence_source) VALUES
  (3, 'TDS_HIGH', 8, 'COMPLIANCE', 'TDS', 1202, 500, 'SUPPORTED', 'DEVICE'),
  (3, 'EC_HIGH', 10, 'SCREENING', 'EC', 1850, 750, 'SUPPORTED', 'DEVICE'),
  (4, 'TDS_HIGH', 8, 'COMPLIANCE', 'TDS', 1202, 500, 'SUPPORTED', 'DEVICE'),
  (4, 'EC_HIGH', 10, 'SCREENING', 'EC', 1850, 750, 'SUPPORTED', 'DEVICE'),
  (5, 'PH_HIGH', 5, 'COMPLIANCE', 'PH', 8.9, 8.5, 'SUPPORTED', 'DEVICE'),
  (6, 'TURBIDITY_HIGH', 6, 'COMPLIANCE', 'TURBIDITY', 6.5, 2, 'SUPPORTED', 'DEVICE'),
  (8, 'PH_LOW', 5, 'COMPLIANCE', 'PH', 6.1, 6.5, 'SUPPORTED', 'DEVICE'),
  (9, 'TDS_HIGH', 8, 'COMPLIANCE', 'TDS', 1560, 500, 'SUPPORTED', 'DEVICE'),
  (9, 'EC_HIGH', 10, 'SCREENING', 'EC', 2400, 750, 'SUPPORTED', 'DEVICE'),
  (12, 'TDS_HIGH', 8, 'COMPLIANCE', 'TDS', 1120, 500, 'SUPPORTED', 'LAB_VERIFIED'),
  (12, 'HARDNESS_HIGH', 9, 'COMPLIANCE', 'HARDNESS', 380, 250, 'SUPPORTED', 'LAB_VERIFIED'),
  (12, 'EC_HIGH', 10, 'SCREENING', 'EC', 1850, 750, 'SUPPORTED', 'DEVICE'),
  (13, 'TURBIDITY_HIGH', 6, 'COMPLIANCE', 'TURBIDITY', 6.5, 2, 'SUPPORTED', 'DEVICE'),
  (13, 'COLOUR_HIGH', 7, 'COMPLIANCE', 'COLOUR', 25, 15, 'SUPPORTED', 'LAB_VERIFIED');

-- ---------------------------------------------------------------------
-- Step 10 · Treatment results (Should)
-- ---------------------------------------------------------------------
-- 32 · treatment_recommendation (device-only salts -> CONFIRM_FIRST; lab-verified -> RECOMMEND)
SET IDENTITY_INSERT dbo.treatment_recommendation ON;
INSERT INTO dbo.treatment_recommendation (recommendation_id, assessment_id, [rank], status, technology_id, rule_id, caution_key) VALUES
  (1, 4, 1, 'CONFIRM_FIRST', NULL, 5, NULL),
  (2, 4, 2, 'CONFIRM_FIRST', NULL, 7, NULL),
  (3, 6, 1, 'RECOMMEND', 3, 2, 'CAUTION_BACTERIA_NOT_TESTED'),
  (4, 9, 1, 'CONFIRM_FIRST', NULL, 5, NULL),
  (5, 9, 2, 'CONFIRM_FIRST', NULL, 7, NULL),
  (6, 12, 1, 'RECOMMEND', 6, 5, 'CAUTION_BACTERIA_NOT_TESTED'),
  (7, 12, 2, 'RECOMMEND', 5, 4, 'CAUTION_BACTERIA_NOT_TESTED'),
  (8, 13, 1, 'RECOMMEND', 3, 2, 'CAUTION_BACTERIA_NOT_TESTED');
SET IDENTITY_INSERT dbo.treatment_recommendation OFF;

-- 33 · treatment_item_finding
INSERT INTO dbo.treatment_item_finding (recommendation_id, assessment_id, finding_code) VALUES
  (1, 4, 'TDS_HIGH'),
  (2, 4, 'EC_HIGH'),
  (3, 6, 'TURBIDITY_HIGH'),
  (4, 9, 'TDS_HIGH'),
  (5, 9, 'EC_HIGH'),
  (6, 12, 'TDS_HIGH'),
  (6, 12, 'HARDNESS_HIGH'),
  (7, 12, 'HARDNESS_HIGH'),
  (8, 13, 'TURBIDITY_HIGH'),
  (8, 13, 'COLOUR_HIGH');

-- 34 · treatment_item_test
INSERT INTO dbo.treatment_item_test (recommendation_id, parameter, test_role) VALUES
  (1, 'TDS', 'CONFIRM_FIRST'),
  (1, 'CHLORIDE', 'CONFIRM_FIRST'),
  (2, 'TDS', 'CONFIRM_FIRST'),
  (2, 'CHLORIDE', 'CONFIRM_FIRST'),
  (2, 'HARDNESS', 'CONFIRM_FIRST'),
  (3, 'TURBIDITY', 'PRE_PURCHASE'),
  (4, 'TDS', 'CONFIRM_FIRST'),
  (4, 'CHLORIDE', 'CONFIRM_FIRST'),
  (5, 'TDS', 'CONFIRM_FIRST'),
  (5, 'HARDNESS', 'CONFIRM_FIRST'),
  (6, 'CHLORIDE', 'PRE_PURCHASE'),
  (7, 'IRON', 'PRE_PURCHASE'),
  (7, 'MANGANESE', 'PRE_PURCHASE'),
  (8, 'TURBIDITY', 'PRE_PURCHASE');

-- 35 · treatment_answer
SET IDENTITY_INSERT dbo.treatment_answer ON;
INSERT INTO dbo.treatment_answer (answer_id, household_test_id, treatment_set_version, question_key, answer, answered_at) VALUES
  (1, 2, 2, 'Q_MAINS_POWER', 'YES', '2026-11-12 12:30:00'),
  (2, 2, 2, 'Q_BUDGET', 'MEDIUM', '2026-11-12 12:31:00'),
  (3, 2, 2, 'Q_HOUSEHOLD_SIZE', '4_6', '2026-11-12 12:31:00'),
  (4, 2, 2, 'Q_STORAGE_TANK', 'YES', '2026-11-12 12:32:00'),
  (5, 5, 2, 'Q_MAINS_POWER', 'NO', '2026-11-13 13:40:00'),
  (6, 5, 2, 'Q_MAINTENANCE_TIME', 'UNDER_30_MIN', '2026-11-13 13:41:00');
SET IDENTITY_INSERT dbo.treatment_answer OFF;

-- ---------------------------------------------------------------------
-- Purifier monitoring (Device 2) · NEW in v2.1
-- ---------------------------------------------------------------------
-- NEW · purifier_installation (monitor SWI-D2-0003 moved from house 9 to house 21; the purifier model is unknown, so NULL)
SET IDENTITY_INSERT dbo.purifier_installation ON;
INSERT INTO dbo.purifier_installation (installation_id, device_id, household_id, purifier_label, purifier_model, installed_at, uninstalled_at, status) VALUES
  (1, 'SWI-D2-0005', 1, 'Old kitchen RO unit', NULL, '2026-09-01 04:30:00', '2026-10-15 04:30:00', 'REMOVED'),
  (2, 'SWI-D2-0001', 1, 'Kitchen RO purifier', NULL, '2026-10-20 04:30:00', NULL, 'ACTIVE'),
  (3, 'SWI-D2-0002', 2, 'Under-sink UV purifier', NULL, '2026-10-21 05:30:00', NULL, 'ACTIVE'),
  (4, 'SWI-D2-0003', 3, 'Gravity filter with UV', NULL, '2026-10-01 03:30:00', '2026-11-05 03:30:00', 'REMOVED'),
  (5, 'SWI-D2-0003', 4, 'UV purifier', NULL, '2026-11-06 04:00:00', NULL, 'ACTIVE'),
  (6, 'SWI-D2-0004', 5, 'Community UV unit', NULL, '2026-11-02 02:30:00', NULL, 'ACTIVE');
SET IDENTITY_INSERT dbo.purifier_installation OFF;

-- NEW · purifier_reading (one event can carry several metrics; reading 6 failed validation)
SET IDENTITY_INSERT dbo.purifier_reading ON;
INSERT INTO dbo.purifier_reading (reading_id, installation_id, device_event_id, metric_code, numeric_value, state_value, unit, valid, device_time, received_at) VALUES
  (1, 2, 'd2-0001-ev-0151', 'FLOW_RATE', 1.8, NULL, 'L/min', 1, '2026-11-20 01:30:00', '2026-11-20 01:30:00'),
  (2, 2, 'd2-0001-ev-0151', 'RUNTIME_HOURS', 412.5, NULL, 'h', 1, '2026-11-20 01:30:00', '2026-11-20 01:30:00'),
  (3, 3, 'd2-0002-ev-0088', 'UV_ELECTRICAL_STATE', NULL, 'UV_ON', NULL, 1, '2026-11-18 01:00:00', '2026-11-18 01:00:00'),
  (4, 3, 'd2-0002-ev-0092', 'UV_ELECTRICAL_STATE', NULL, 'UV_OFF', NULL, 1, '2026-11-19 01:00:00', '2026-11-19 01:01:00'),
  (5, 5, 'd2-0003-ev-0230', 'RUNTIME_HOURS', 980, NULL, 'h', 1, '2026-11-21 12:30:00', '2026-11-21 12:30:00'),
  (6, 6, 'd2-0004-ev-0017', 'FLOW_RATE', NULL, NULL, 'L/min', 0, '2026-11-22 02:45:00', '2026-11-22 02:46:00'),
  (7, 3, 'd2-0002-ev-0097', 'UV_ELECTRICAL_STATE', NULL, 'UV_ON', NULL, 1, '2026-11-20 01:00:00', '2026-11-20 01:00:00');
SET IDENTITY_INSERT dbo.purifier_reading OFF;

-- NEW · purifier_alert (alert 3 is a scheduled reminder with no trigger reading)
SET IDENTITY_INSERT dbo.purifier_alert ON;
INSERT INTO dbo.purifier_alert (alert_id, installation_id, trigger_reading_id, alert_type, status, dedupe_key, created_at) VALUES
  (1, 3, 4, 'UV_FAULT', 'OPEN', 'uv_fault:2026-11-19', '2026-11-19 01:02:00'),
  (2, 5, 5, 'FILTER_SERVICE_DUE', 'OPEN', 'filter_due:1000h', '2026-11-21 12:31:00'),
  (3, 2, NULL, 'FILTER_SERVICE_DUE', 'OPEN', 'filter_due:2026-12', '2026-11-19 21:30:00'),
  (4, 6, 6, 'SENSOR_INVALID_READING', 'OPEN', 'invalid:flow:2026-11-22', '2026-11-22 02:47:00'),
  (5, 4, NULL, 'FILTER_SERVICE_DUE', 'OPEN', 'filter_due:2026-11', '2026-10-31 21:30:00');
SET IDENTITY_INSERT dbo.purifier_alert OFF;

-- alerts only move forward: OPEN -> ACKNOWLEDGED -> RESOLVED
UPDATE dbo.purifier_alert SET status='ACKNOWLEDGED' WHERE alert_id=1;

UPDATE dbo.purifier_alert SET status='RESOLVED', resolved_at='2026-11-20 01:01:00' WHERE alert_id=1;

UPDATE dbo.purifier_alert SET status='ACKNOWLEDGED' WHERE alert_id=3;

UPDATE dbo.purifier_alert SET status='RESOLVED', resolved_at='2026-11-04 09:30:00' WHERE alert_id=5;

-- ---------------------------------------------------------------------
-- Step 11 · Notices and operations
-- ---------------------------------------------------------------------
-- 36 · notice: about one water test OR one purifier alert, never both
SET IDENTITY_INSERT dbo.notice ON;
INSERT INTO dbo.notice (notice_id, household_id, test_id, purifier_alert_id, event, created_at, read_at) VALUES
  (1, 1, 'WT-1001', NULL, 'NEW_RESULT', '2026-11-10 03:55:00', '2026-11-10 06:30:00'),
  (2, 1, 'WT-1001', NULL, 'RESULT_UPDATED', '2026-11-12 04:32:00', NULL),
  (3, 2, 'WT-1002', NULL, 'RESULT_UPDATED', '2026-11-12 05:52:00', '2026-11-12 12:30:00'),
  (4, 3, 'WT-1003', NULL, 'NEW_RESULT', '2026-11-11 02:50:00', '2026-11-11 03:35:00'),
  (5, 4, 'WT-1004', NULL, 'RESULT_UPDATED', '2026-11-13 03:32:00', NULL),
  (6, 5, 'WT-1005', NULL, 'RETEST_NEEDED', '2026-11-12 05:01:00', '2026-11-12 05:30:00'),
  (7, 3, 'WT-1008', NULL, 'NEW_RESULT', '2026-11-15 04:01:00', NULL),
  (8, 2, NULL, 1, 'PURIFIER_ALERT', '2026-11-19 01:03:00', '2026-11-19 01:30:00'),
  (9, 4, NULL, 2, 'PURIFIER_ALERT', '2026-11-21 12:32:00', NULL),
  (10, 1, NULL, 3, 'PURIFIER_ALERT', '2026-11-19 21:31:00', '2026-11-20 02:30:00'),
  (11, 5, NULL, 4, 'PURIFIER_ALERT', '2026-11-22 02:48:00', NULL);
SET IDENTITY_INSERT dbo.notice OFF;

-- 37 · delivery (one SMS failed after 3 tries, so a push was sent instead)
SET IDENTITY_INSERT dbo.delivery ON;
INSERT INTO dbo.delivery (delivery_id, notice_id, channel, status, attempts) VALUES
  (1, 1, 'SMS', 'SENT', 1),
  (2, 2, 'SMS', 'SENT', 1),
  (3, 3, 'PUSH', 'SENT', 1),
  (4, 5, 'SMS', 'FAILED', 3),
  (5, 5, 'PUSH', 'SENT', 1),
  (6, 6, 'SMS', 'QUEUED', 0),
  (7, 8, 'PUSH', 'SENT', 1),
  (8, 9, 'SMS', 'SENT', 1),
  (9, 11, 'SMS', 'QUEUED', 0);
SET IDENTITY_INSERT dbo.delivery OFF;

-- 38 · outbox_event
SET IDENTITY_INSERT dbo.outbox_event ON;
INSERT INTO dbo.outbox_event (event_id, event_key, type, payload, status, attempts, next_try_at) VALUES
  (1, 'reassess:1', 'REASSESS_TEST', '{"test_id": "WT-1001", "lab_result_id": 1}', 'DONE', 1, '2026-11-12 04:30:00'),
  (2, 'reassess:2', 'REASSESS_TEST', '{"test_id": "WT-1002", "lab_result_id": 2}', 'DONE', 1, '2026-11-12 05:30:00'),
  (3, 'reassess:3', 'REASSESS_TEST', '{"test_id": "WT-1002", "lab_result_id": 3}', 'DONE', 2, '2026-11-12 05:50:00'),
  (4, 'reassess:5', 'REASSESS_TEST', '{"test_id": "WT-1004", "lab_result_id": 5}', 'DONE', 1, '2026-11-13 03:30:00'),
  (5, 'notice:5', 'NOTICE', '{"notice_id": 5}', 'FAILED', 3, '2026-11-13 04:00:00'),
  (6, 'notice:6', 'NOTICE', '{"notice_id": 6}', 'PENDING', 0, '2026-11-24 09:30:00'),
  (7, 'reassess:9', 'REASSESS_TEST', '{"test_id": "WT-1001", "lab_result_id": 9}', 'DONE', 1, '2026-11-12 04:35:00'),
  (8, 'reassess:10', 'REASSESS_TEST', '{"test_id": "WT-1004", "lab_result_id": 10}', 'DONE', 1, '2026-11-13 03:20:00'),
  (9, 'purifier_alert:1', 'NOTICE', '{"notice_id": 8, "alert_id": 1}', 'DONE', 1, '2026-11-19 01:03:00');
SET IDENTITY_INSERT dbo.outbox_event OFF;

-- 39 · audit_event
SET IDENTITY_INSERT dbo.audit_event ON;
INSERT INTO dbo.audit_event (event_id, actor_id, actor_role, action, entity, entity_id, [at], request_id, details) VALUES
  (1, NULL, 'DEVICE', 'UPLOAD_TEST', 'test', 'WT-1001', '2026-11-10 03:53:00', 'req-a101', '{"device_id": "SWI-D1-0001"}'),
  (2, 1, 'TECHNICIAN', 'SUBMIT_LAB_RESULT', 'lab_result', '1', '2026-11-11 09:30:00', 'req-a102', NULL),
  (3, 3, 'LAB_REVIEWER', 'VERIFY_LAB_RESULT', 'lab_result', '1', '2026-11-12 04:30:00', 'req-a103', '{"state": "VERIFIED"}'),
  (4, 4, 'LAB_REVIEWER', 'RETURN_LAB_RESULT', 'lab_result', '4', '2026-11-12 10:30:00', 'req-a104', '{"reason": "unit"}'),
  (5, NULL, 'SYSTEM', 'REASSESS_TEST', 'assessment', '12', '2026-11-12 05:51:00', 'req-a105', '{"supersedes": 4}'),
  (6, 1, 'TECHNICIAN', 'UNLINK_HOUSEHOLD_TEST', 'household_test', '4', '2026-11-12 04:55:00', 'req-a106', '{"reason": "wrong family"}'),
  (7, 5, 'ADMIN', 'PUBLISH_RULE_SET', 'rule_set', '3', '2026-11-01 02:30:00', 'req-a107', NULL),
  (8, 5, 'ADMIN', 'UNINSTALL_PURIFIER_MONITOR', 'purifier_installation', '4', '2026-11-05 03:30:00', 'req-a108', '{"device_id": "SWI-D2-0003"}'),
  (9, NULL, 'DEVICE', 'PURIFIER_TELEMETRY', 'purifier_reading', '4', '2026-11-19 01:01:00', 'req-a109', '{"device_id": "SWI-D2-0002"}'),
  (10, 1, 'TECHNICIAN', 'RESOLVE_PURIFIER_ALERT', 'purifier_alert', '1', '2026-11-20 01:01:00', 'req-a110', NULL);
SET IDENTITY_INSERT dbo.audit_event OFF;

COMMIT TRANSACTION;
GO
PRINT 'Sample data v2.1 loaded';
GO
-- Row count of every table (all 46 should be 5 or more)
-- Row counts: every table should show 5 or more
SELECT table_name, table_rows_exact FROM (
  SELECT 'site' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.site
UNION ALL   SELECT 'household' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.household
UNION ALL   SELECT 'user_account' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.user_account
UNION ALL   SELECT 'technician_site' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.technician_site
UNION ALL   SELECT 'invitation' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.invitation
UNION ALL   SELECT 'device' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.device
UNION ALL   SELECT 'device_nonce' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.device_nonce
UNION ALL   SELECT 'calibration' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.calibration
UNION ALL   SELECT 'source_reference' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.source_reference
UNION ALL   SELECT 'rule_set' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.rule_set
UNION ALL   SELECT 'rule_limit' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.rule_limit
UNION ALL   SELECT 'required_test' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.required_test
UNION ALL   SELECT 'message_set' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.message_set
UNION ALL   SELECT 'message_template' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.message_template
UNION ALL   SELECT 'health_guidance' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.health_guidance
UNION ALL   SELECT 'treatment_set' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.treatment_set
UNION ALL   SELECT 'treatment_technology' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.treatment_technology
UNION ALL   SELECT 'treatment_capability' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.treatment_capability
UNION ALL   SELECT 'recommendation_rule' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.recommendation_rule
UNION ALL   SELECT 'recommendation_rule_test' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.recommendation_rule_test
UNION ALL   SELECT 'treatment_question' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.treatment_question
UNION ALL   SELECT 'rule_package' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.rule_package
UNION ALL   SELECT 'device_package' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.device_package
UNION ALL   SELECT 'test' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.test
UNION ALL   SELECT 'measurement' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.measurement
UNION ALL   SELECT 'lab_sample' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.lab_sample
UNION ALL   SELECT 'lab_result' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.lab_result
UNION ALL   SELECT 'household_test' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.household_test
UNION ALL   SELECT 'assessment' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.assessment
UNION ALL   SELECT 'assessment_input' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.assessment_input
UNION ALL   SELECT 'finding' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.finding
UNION ALL   SELECT 'treatment_recommendation' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.treatment_recommendation
UNION ALL   SELECT 'treatment_item_finding' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.treatment_item_finding
UNION ALL   SELECT 'treatment_item_test' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.treatment_item_test
UNION ALL   SELECT 'treatment_answer' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.treatment_answer
UNION ALL   SELECT 'notice' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.notice
UNION ALL   SELECT 'delivery' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.delivery
UNION ALL   SELECT 'outbox_event' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.outbox_event
UNION ALL   SELECT 'audit_event' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.audit_event
UNION ALL   SELECT 'parameter_definition' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.parameter_definition
UNION ALL   SELECT 'sensor_probe' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.sensor_probe
UNION ALL   SELECT 'probe_capability' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.probe_capability
UNION ALL   SELECT 'water_source' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.water_source
UNION ALL   SELECT 'purifier_installation' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.purifier_installation
UNION ALL   SELECT 'purifier_reading' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.purifier_reading
UNION ALL   SELECT 'purifier_alert' AS table_name, COUNT(*) AS table_rows_exact FROM dbo.purifier_alert
) AS counts
ORDER BY table_rows_exact, table_name;
GO
