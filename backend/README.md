# Smart Water Intelligence: backend (FastAPI + SQL Server)

The API that the ESP32 robots, the purifier monitors and the frontend all talk to.
Contract: `docs/Smart_Water_API_Contract_v1_draft.pdf`. Guide for beginners: `docs/Backend_Explained_for_Students.pdf`.
While it runs, every endpoint can be tried at http://localhost:8000/docs

## Folder structure

```
backend/
├── app/
│   ├── main.py                 # creates the app: CORS, error handlers, routes
│   ├── api/
│   │   ├── deps.py             # SessionDep, current_user, require_role
│   │   └── v1/
│   │       ├── __init__.py     # joins all routers under /api/v1
│   │       └── routers/        # CONTROLLERS: health, auth, me, device, tech, lab, admin
│   ├── core/
│   │   ├── config.py           # settings from .env
│   │   ├── security.py         # PIN hashing, login tokens, robot signature check
│   │   ├── errors.py           # AppError, the error reply, SQL Server error -> API error
│   │   └── clock.py            # utc_now(), to_utc()
│   ├── db/
│   │   ├── base.py             # the Base class every model uses
│   │   └── session.py          # the connection to SQL Server, and get_session()
│   ├── models/                 # ENTITY MODELS: one file = one table (46 files, e.g. household.py, measurement.py)
│   ├── schemas/                # PYDANTIC: data in and out of the API (auth, device, family, household, lab, common)
│   ├── repositories/           # queries, using the models (one file per area)
│   ├── services/               # business rules (assessment_engine.py is pure Python, no database)
│   └── workers/
│       └── outbox_worker.py    # background jobs, e.g. reassess a test after a lab result
├── alembic/                    # MIGRATIONS
│   ├── env.py                  # connects with the swi_migrate login, ignores sysdiagrams
│   ├── script.py.mako          # the template for new migration files
│   └── versions/
│       └── 0004_baseline_v001_to_v004.py   # the starting point: V001-V004 are already in the database
├── tests/                      # pytest, no database needed (fakes.py replaces it)
├── scripts/                    # create_logins.sql, setup_dev.ps1, make_dev_keys.py, set_dev_pin.py, fake_robot.py
├── alembic.ini
├── pyproject.toml              # ruff and pytest settings
├── requirements.txt
├── requirements-dev.txt
└── .env.example                # copy to .env and fill in YOUR values (never commit .env)
```

## The layers

```
request ──> routers/       read the request, check the role, call ONE service, send the reply
              │
              ▼
            services/      decide what happens and in what order; raise AppError if something is not allowed
              │
              ▼
            repositories/  read and write rows through the entity models; nothing else
              │
              ▼
            SQL Server     CHECK constraints, filtered indexes and 80 triggers guard the data a second time
```

| Folder | May use | Must never |
| --- | --- | --- |
| `routers/` | schemas, deps, services | contain queries or business rules |
| `services/` | repositories, other services, core | know about HTTP (status codes come from AppError) |
| `repositories/` | the session and the entity models | commit, roll back, or make decisions |
| `models/` | SQLAlchemy | be sent to the frontend directly (use a schema) |
| `schemas/` | Pydantic | touch the database |

**One request = one session = one transaction.** An endpoint asks for `session: SessionDep`. When it finishes
without an error, everything it changed is saved. If anything fails (an AppError, a trigger refusing the data,
a bug), nothing is saved.

**Tables with triggers** (29 of the 46) have `"implicit_returning": False` in their model, because SQL Server
does not allow `OUTPUT INSERTED` on them. Copy that line when you add a model for a table with triggers.

## First-time setup (Windows, VS Code)

1. Install Python 3.12+, Git, **ODBC Driver 18 for SQL Server**, SQL Server Developer + SSMS, and VS Code.
2. Build the database: follow `database/README.md` (V001 to V004, sample data, proof queries).
3. Create the logins: open `scripts/create_logins.sql` in SSMS, put in **your own** two passwords, run it.
4. In VS Code open the `backend` folder, then in a PowerShell terminal:
   ```powershell
   .\scripts\setup_dev.ps1        # makes .venv, installs packages, creates .env from .env.example
   ```
   Edit `.env`: the two passwords, and a long random `JWT_SECRET`
   (`python -c "import secrets; print(secrets.token_urlsafe(48))"`).
5. Tell Alembic where the database starts (once):
   ```powershell
   alembic stamp 0004_baseline
   alembic current                # should say: 0004_baseline (head)
   alembic check                  # should say: No new upgrade operations detected.
   ```
6. Dev keys, and PINs you know (the sample data has made-up PIN hashes):
   ```powershell
   python scripts/make_dev_keys.py
   python -m scripts.set_dev_pin family.nallur12 246810
   python -m scripts.set_dev_pin tech.kumar 135790
   python -m scripts.set_dev_pin rev.nila 975310
   ```
7. Run it: `uvicorn app.main:app --reload` (or F5 in VS Code, "API (uvicorn, reload)").
   - http://localhost:8000/api/v1/health/db should say "ok" and show published rule set 3.
   - http://localhost:8000/docs : click **Authorize**, log in through `/auth/login`, try `/me/tests`.
8. Play the robot: `python scripts/fake_robot.py --tds-high`. It prints the server's judgement and a claim code;
   log in as a family and claim the test with `POST /me/tests/claim`.
9. Before every push: `pytest` and `ruff check .`

## Changing the database

Never change a table by hand in SSMS. Change the entity model, then:

```powershell
git checkout main; git pull
alembic heads                                   # must show exactly one head
alembic revision --autogenerate -m "add preferred language to user_account"
# READ the new file in alembic/versions/. Add by hand what autogenerate cannot see
# (CHECK constraints, triggers, filtered indexes). Make sure downgrade() undoes upgrade().
alembic upgrade head
alembic downgrade -1                            # test the undo ...
alembic upgrade head                            # ... and apply it again
```

Commit the model change and the migration file together, in one pull request.
Alembic never drops anything that only exists in the database (indexes, triggers, two-column keys); write those by hand.

## What is built and what is next

| Sprint | Built now | Still to build (these answer 501 NOT_IMPLEMENTED) |
| --- | --- | --- |
| 1 Foundation | settings, session, error format, SQL Server error mapping, login with lock-out, sign-up, refresh, /me, PIN change, roles, CORS, health | logout on the server (needs a refresh_token table: a migration) |
| 2 Robot to result | device signature + nonce, `POST /device/tests`, assessment engine + SERVER assessment, calibrations, package download, fake robot | DEVICE assessment from the robot's own judgement, `/tech/tests/{id}`, `/tech/devices`, calibrations due |
| 3 Family | households, invitations, sign-up, claim, my tests, result detail in ta/si/en, notices | in-person link and unlink, water source on a test, history |
| 4 Lab | submit, verify (two-person, queues a reassessment), return, outbox worker | review queue, samples, corrections, plausibility checks |
| 5 Treatment, purifiers | purifier events, family purifier view | TreatmentService (steps written in the file), alerts, installations |
| 6 Admin | | users, sets, publish, packages, audit, dashboard |

Pick a stub, read its line in the contract, follow the recipe in the guide (schema, repository, service,
router, test), and open a pull request.
