-- Run once as an admin in SSMS, after V001-V004. Put in your OWN strong passwords; never commit them.
--
-- swi_app      : the login the API uses. It can read and write data, but cannot change tables.
-- swi_migrate  : the login Alembic uses. It can also create and change tables (migrations).

USE [master];
IF SUSER_ID(N'swi_app') IS NULL
    CREATE LOGIN swi_app WITH PASSWORD = N'<choose-a-strong-password>', CHECK_POLICY = ON;
IF SUSER_ID(N'swi_migrate') IS NULL
    CREATE LOGIN swi_migrate WITH PASSWORD = N'<choose-another-strong-password>', CHECK_POLICY = ON;
GO

USE [smart_water];

-- the API
IF USER_ID(N'swi_app') IS NULL
    CREATE USER swi_app FOR LOGIN swi_app;
GRANT SELECT, INSERT, UPDATE ON SCHEMA::dbo TO swi_app;
-- deletes are only needed for device_nonce clean-up (old nonces)
GRANT DELETE ON dbo.device_nonce TO swi_app;

-- migrations
IF USER_ID(N'swi_migrate') IS NULL
    CREATE USER swi_migrate FOR LOGIN swi_migrate;
ALTER ROLE db_ddladmin   ADD MEMBER swi_migrate;   -- create and change tables, triggers, indexes
ALTER ROLE db_datareader ADD MEMBER swi_migrate;
ALTER ROLE db_datawriter ADD MEMBER swi_migrate;   -- needed for the alembic_version table
GO
