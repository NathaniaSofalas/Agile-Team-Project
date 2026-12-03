# Database (SQL Server 2019+)

These scripts build the database the first time. Run them in SSMS with **Query > SQLCMD Mode** on, in this order:

1. migrations/SQLServer_V001.sql
2. migrations/SQLServer_V002.sql
3. migrations/SQLServer_V003.sql
4. migrations/SQLServer_V004.sql
5. seed/SQLServer_Seed_Sample_Data_v2.1.sql   (sample data for development)
6. queries/SQLServer_Proof_Queries.sql        (checks everything works)
7. backend/scripts/create_logins.sql          (the swi_app and swi_migrate logins, with your own passwords)

Then tell Alembic the database is at the starting point (once, in the `backend` folder):

    python -m alembic stamp 0004_baseline

## After that: every change is an Alembic migration

V001 to V004 are finished and never edited again. New changes (a new column, table, trigger or index) are made
as Alembic migrations in `backend/alembic/versions/`, so every student's database gets them with
`python -m alembic upgrade head`. See `docs/Backend_Explained_for_Students.pdf`, section "Migrations in practice".

## Notes

- Back up before applying a migration to a database that has real data.
- If SSMS says "Could not obtain information about Windows NT group/user" when you make a diagram:
  `ALTER AUTHORIZATION ON DATABASE::smart_water TO sa;`
- Logins (once per machine; your OWN passwords, never committed):
  - `swi_app`: the API. Reads and writes data; cannot change tables.
  - `swi_migrate`: Alembic. Can also create and change tables.
