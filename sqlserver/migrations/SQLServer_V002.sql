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
IF OBJECT_ID(N'dbo.measurement', N'U') IS NULL OR OBJECT_ID(N'dbo.parameter_definition', N'U') IS NOT NULL THROW 51000, 'V002 requires the V001 schema', 1;
GO
BEGIN TRANSACTION;
GO
ALTER TABLE dbo.measurement DROP CONSTRAINT ck_enum_measurement_parameter;
ALTER TABLE dbo.measurement WITH CHECK ADD CONSTRAINT ck_enum_measurement_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','TDS','COLOUR'));
GO
ALTER TABLE dbo.calibration DROP CONSTRAINT ck_enum_calibration_parameter;
ALTER TABLE dbo.calibration WITH CHECK ADD CONSTRAINT ck_enum_calibration_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','TDS','COLOUR'));
GO
ALTER TABLE dbo.lab_result DROP CONSTRAINT ck_enum_lab_result_parameter;
ALTER TABLE dbo.lab_result WITH CHECK ADD CONSTRAINT ck_enum_lab_result_parameter CHECK ([parameter] IN ('E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','PH','EC','TURBIDITY','COLOUR'));
GO
ALTER TABLE dbo.rule_limit DROP CONSTRAINT ck_enum_rule_limit_parameter;
ALTER TABLE dbo.rule_limit WITH CHECK ADD CONSTRAINT ck_enum_rule_limit_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','COLOUR'));
GO
ALTER TABLE dbo.required_test DROP CONSTRAINT ck_enum_required_test_parameter;
ALTER TABLE dbo.required_test WITH CHECK ADD CONSTRAINT ck_enum_required_test_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','COLOUR'));
GO
ALTER TABLE dbo.treatment_capability DROP CONSTRAINT ck_enum_treatment_capability_parameter;
ALTER TABLE dbo.treatment_capability WITH CHECK ADD CONSTRAINT ck_enum_treatment_capability_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','COLOUR'));
GO
ALTER TABLE dbo.recommendation_rule_test DROP CONSTRAINT ck_enum_recommendation_rule_test_parameter;
ALTER TABLE dbo.recommendation_rule_test WITH CHECK ADD CONSTRAINT ck_enum_recommendation_rule_test_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','COLOUR'));
GO
ALTER TABLE dbo.finding DROP CONSTRAINT ck_enum_finding_parameter;
ALTER TABLE dbo.finding WITH CHECK ADD CONSTRAINT ck_enum_finding_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','COLOUR'));
GO
ALTER TABLE dbo.treatment_item_test DROP CONSTRAINT ck_enum_treatment_item_test_parameter;
ALTER TABLE dbo.treatment_item_test WITH CHECK ADD CONSTRAINT ck_enum_treatment_item_test_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','COLOUR'));
GO

COMMIT TRANSACTION;
GO
PRINT 'V002 completed';
GO
