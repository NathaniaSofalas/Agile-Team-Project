# FLOH2O Smart Water Intelligence: project status and memory

This file is the project's memory. It says what is done, what is left, how the folders work, which
decisions are final, and how every problem we met so far was fixed.

**Who reads it:** the group leader, the backend and frontend students, and any AI assistant
(Claude, ChatGPT, Copilot ...) that is asked to help. If you use an AI assistant, give it this file first.

**Last updated:** 2026-12-08 · **Repository:** https://github.com/NathaniaSofalas/Agile-Team-Project (private, the team repository)

---

## 1. How the work is tracked, and how this file stays up to date

Two places, each with one job:

| Where | Job | Who updates it |
| --- | --- | --- |
| **GitHub Issues + the project board "FLOH2O board"** | Day-to-day tasks: who is doing what, what is in progress, what is done | Everyone. Each task is an issue whose title starts with its ID (e.g. `[B4] GET /tech/devices`). A pull request that says `Closes #12` closes the issue and moves its card to Done when merged |
| **This file** | The memory: decisions, folders, problems and fixes, history, and the index of task IDs | **The group leader only**, once a week. Students never edit it, so it never causes merge conflicts |

**The weekly routine (leader, about 10 minutes):**
1. Open the board. For every card that moved to Done this week, move its row from section 6 to section 5
   with the date and the pull request number.
2. Read the merged pull requests' "For PROJECT_STATUS.md" part. Copy new decisions into section 4 and new
   problems with their fixes into section 8.
3. Add one line per week to the history in section 10.
4. Commit on a branch `docs/status-YYYY-MM-DD`, open a pull request, merge.

**Rules:** never delete history lines (write a new line instead); never write passwords, tokens, keys or
`.env` content here; a new task gets a new ID (next free number in its letter group) and an issue.

**Setting up the issues and the board (once):** see `.github/setup/create_issues.py`. It creates the labels,
all the tasks in section 6 as issues, and the board.

---

## 2. The project in one page

| Item | Value |
| --- | --- |
| Project | Smart Water Intelligence (FLOH2O), student group project |
| What it does | Device 1: ESP32 robot tests well and tap water (pH, EC/TDS, turbidity, temperature, ...). Device 2: monitors household purifiers. Families see their results in Tamil, Sinhala or English, with the standard each limit comes from. The system never says water is "safe"; it says which tests were within limits |
| Database | **SQL Server 2019+ Developer edition only** (SQL Server 2025 on the leader's laptop). 46 tables, 80 triggers. MySQL is not used anywhere |
| Backend | Python 3.12+ (3.14 tested), FastAPI, Pydantic, SQLAlchemy 2 (ORM), Alembic (migrations), pytest, ruff |
| Frontend | HTML, CSS, TypeScript, JavaScript, built by a separate student group. Talks to the backend only through the API |
| Groups | Backend group, frontend group, firmware (ESP32), DBA / group leader (Maremutt) |
| GitHub | `NathaniaSofalas/Agile-Team-Project` (the team repository, 5 members), one branch `main`, private. Moved here from `darani06/FLOH2O-smart-water` on 2026-12-08 |
| On a laptop | `D:\smart-water` (keep it outside OneDrive, Desktop and Documents) |
| Main documents (in `docs/`) | API contract v1 draft, data dictionary v2.2, ER diagram v2.2, Backend Explained for Students |

---

## 3. Folder structure: what each folder is, and who touches it

Legend: **WORK** = students write code here · **READ** = read it, change only with the group's agreement ·
**FROZEN** = never edit · **SYSTEM** = made by tools, never edit, never commit · **SECRET** = never commit · **TEAM** = the team's earlier files, never move or change

```
D:\smart-water\                          the Git repository (one repo, both groups)
├── .git\                                SYSTEM  Git's own database. Never touch
├── .github\                             READ    GitHub settings
│   ├── workflows\backend-ci.yml                 runs pytest + ruff when backend/ changes
│   ├── workflows\frontend-ci.yml                runs the frontend build when frontend/ changes
│   ├── CODEOWNERS                               who must approve changes to each folder
│   ├── pull_request_template.md                 the checklist every pull request fills in ("Closes #...")
│   ├── ISSUE_TEMPLATE\                          the forms for a new Task or Problem issue
│   └── setup\                                   create_issues.py + issues.json: makes labels, issues, board (run once)
├── backend\                             backend group
│   ├── .venv\                           SYSTEM  Python environment made by setup_dev.ps1. Never commit
│   ├── .vscode\                         READ    VS Code settings and the F5 run buttons
│   ├── .env                             SECRET  your passwords and settings. Never commit, never share
│   ├── .env.example                     READ    the template for .env (no real values)
│   ├── keys\                            SECRET  dev device keys made by make_dev_keys.py. Never commit
│   ├── app\                             WORK    the application
│   │   ├── main.py                      READ    creates the app; rarely changes
│   │   ├── api\deps.py                  READ    SessionDep, current_user, require_role
│   │   ├── api\v1\routers\              WORK    controllers: one short function per endpoint
│   │   ├── schemas\                     WORK    Pydantic shapes of requests and replies
│   │   ├── services\                    WORK    business rules
│   │   ├── repositories\                WORK    database queries through the models
│   │   ├── models\                      READ    46 entity models, one file per table. Change only together with a migration
│   │   ├── core\                        READ    settings, security, errors, clock
│   │   ├── db\                          READ    connection, session, Alembic compare rules
│   │   └── workers\                     WORK    background jobs (outbox worker)
│   ├── alembic\                         READ    migration set-up
│   │   └── versions\                    WORK    new migration files go here. Never edit one that was already applied
│   ├── tests\                           WORK    every feature adds tests here
│   ├── scripts\                         READ    helpers: setup_dev.ps1, create_logins.sql, fake_robot.py,
│   │                                            make_dev_keys.py, set_dev_pin.py, compare_models.py, requests.http
│   ├── alembic.ini, pyproject.toml,     READ    tool settings
│   ├── requirements*.txt                READ    packages; only the backend group changes them
│   └── __pycache__\, .pytest_cache\,    SYSTEM  made by Python and the tools. Ignored by Git. Safe to delete
│       .ruff_cache\
├── frontend\                            frontend group decides what goes inside
│   ├── .env.example                             API_URL=http://localhost:8000/api/v1
│   └── node_modules\                    SYSTEM  (when they add it) never commit
├── sqlserver\                           DBA (named sqlserver because the team's top level already has a file called "Database")
│   ├── migrations\SQLServer_V001-V004.sql FROZEN the original design, already run everywhere
│   ├── seed\                            READ    sample data for development
│   └── queries\                         READ    proof queries that show the project goals are met
├── docs\                                READ    contract, dictionary, ER diagram, student guide, Git and board guide (PDF)
├── firmware\                            firmware team (ESP32)
├── README.md                            READ    how to start, Git rules
├── .gitattributes                       TEAM    the team's original file; leave it as it is
├── Backened doc\, Landing Page\,         TEAM    the team's earlier documents at the top level (diagrams, Figma
│   Database, *.png, *.fig, *.pdf ...            wireframes, project scope, old MySQL notes). Kept exactly as they were
└── PROJECT_STATUS.md                    READ    this file. Only the leader edits it, weekly
```

**What a new backend student must understand first, in this order:**
`docs/Backend_Explained_for_Students.pdf` → `backend/README.md` → `app/api/v1/routers/tech.py`
(`add_household`) → `app/services/tech_service.py` → `app/repositories/household_repo.py` →
`app/models/household.py` → `tests/api/test_api.py`. That one feature shows every layer.

**What they can ignore:** `.git`, `.venv`, `__pycache__`, `.pytest_cache`, `.ruff_cache`, `alembic/env.py`,
`alembic/script.py.mako`, `app/db/*`, `app/core/*` (read them later).

---

## 4. Final decisions (do not reopen these)

| # | Decision | Why |
| --- | --- | --- |
| D1 | SQL Server only. No MySQL scripts, syntax or tools | The university environment and the DBA's expertise |
| D2 | Layers: router → service → repository → database. Never skip a layer | Clear jobs; easy to find and test code |
| D3 | Student-level code: plain `if`/`for`, one idea per line, no lambdas, no generics, comments in plain words | It is a learning project |
| D4 | SQLAlchemy entity models, plain `Column(...)` style, SQL Server types, **one file per table** (46) | Reads side by side with the data dictionary |
| D5 | Table `test` → class `WaterTest` | pytest treats classes named `Test...` as tests |
| D6 | Tables with triggers (29) have `"implicit_returning": False` | SQL Server refuses `OUTPUT INSERTED` on tables with triggers |
| D7 | Endpoints use `session: SessionDep` (`scope="function"`) | Commit happens before the reply, so a refused save is never shown as success |
| D8 | Errors always look like `{"error": {"code", "message", "field"}}` | One piece of frontend code shows any error |
| D9 | V001-V004 stay as SSMS scripts. Alembic starts at `0004_baseline` (`stamp`). Every later change is an Alembic migration | The scripts create the database and hold their own transactions and triggers |
| D10 | Alembic never drops things that exist only in the database, ignores `sysdiagrams`, and does not compare foreign keys | SQL Server reports keys differently; new foreign keys are written by hand with `op.create_foreign_key` |
| D11 | Two logins: `swi_app` (API, data only) and `swi_migrate` (Alembic, can change tables). Each person's own passwords, only in `.env` | Least privilege; no secrets in Git |
| D12 | On Windows run tools as `python -m alembic`, `python -m uvicorn`, `python -m pytest`, `python -m ruff` | Windows 11 Application Control blocks the `.exe` helpers |
| D13 | One repository, folders per group, CODEOWNERS, branches `be/...`, `fe/...`, `db/...`, pull requests into `main` | Groups never edit the same files, so no conflicts |
| D14 | The result never says "safe". States: NOT_ASSESSED, MEASUREMENT_FAILED, OUTSIDE_LIMIT, LIMITED_SCREENING, ALL_EVALUATED_TESTS_WITHIN_LIMITS | Honest about what a field test can and cannot show |
| D15 | Security: PINs hashed with Argon2id; JWT access 15 min, refresh 7 days; invitation and claim codes stored as SHA-256; devices sign every request with HMAC-SHA256 (±300 s, nonce stored) | Standard, explainable security |
| D16 | Students write the marked work themselves and declare AI help as the university's policy asks | Academic integrity |
| D17 | Tasks are tracked as GitHub Issues on one board; `PROJECT_STATUS.md` is edited only by the leader, weekly | One owner per file avoids merge conflicts; issues update themselves from pull requests |
| D18 | The team repository `NathaniaSofalas/Agile-Team-Project` is the only one used. The team's earlier files stay exactly where they are (nothing removed or changed); our project is added beside them, with our SQL folder named `sqlserver/`. The old MySQL notes are history only | One place for all 5 members; the team's work is never touched; SQL Server is the database (D1) |

---

## 5. Completed

| Date | What | Where |
| --- | --- | --- |
| Nov 2026 | Database designed and built: 46 tables, CHECK constraints, filtered unique indexes, 80 triggers (V001-V003 by the DBA, V004 provenance fixes) | `sqlserver/migrations/` |
| Nov 2026 | Sample data and proof queries (robot output, results, lab, recommendations, family view, purifier, traceability, 21 refusal checks) | `sqlserver/seed/`, `sqlserver/queries/` |
| Nov 2026 | Data dictionary v2.2 with table descriptions, ER diagram v2.2 (student edition) | `docs/` |
| Nov 2026 | API contract v1 draft | `docs/Smart_Water_API_Contract_v1_draft.pdf` |
| 2026-12-02 | Database run and checked on SQL Server by the DBA: all proof queries meet the project goals | leader's laptop |
| 2026-12-02 | Backend starter rebuilt: 46 entity models, schemas, repositories with SQLAlchemy, services, routers, Alembic, 52 tests, CI | `backend/` |
| 2026-12-02 | Student guide rewritten for models, schemas, sessions and Alembic (19 pages) | `docs/Backend_Explained_for_Students.pdf` |
| 2026-12-02 | Leader's laptop set up: Git 2.55, Python 3.14.5, ODBC Driver 18, `.venv`, `.env`, logins `swi_app` and `swi_migrate` | `D:\smart-water` |
| 2026-12-02 | Alembic stamped at `0004_baseline`; `alembic check` clean (models match the database) | |
| 2026-12-02 | Tested live against SQL Server: `/health/db` (48 tables, rule set 3), login, `/me/tests`, test detail, robot upload with `fake_robot.py` (signature, readings, server assessment), claim by code | |
| 2026-12-02 | Repository created and first commit pushed (`377c2a4`), backend-ci green | GitHub |
| 2026-12-03 | S1: project memory (`PROJECT_STATUS.md`), issue and pull request templates, issue set-up script, README and guide updates (`6043261`) | GitHub |
| 2026-12-03 | S2: new, different passwords for `swi_app` and `swi_migrate`; `.env` updated; checked with `alembic current` and `/health/db` | leader's laptop |
| 2026-12-03 | Git and Board Guide for team members (14 pages) | `docs/FLOH2O_Git_and_Board_Guide.pdf` |

**Endpoints built and working (25):**

| Group | Endpoints |
| --- | --- |
| health | `GET /health`, `GET /health/db` |
| auth | `POST /auth/login` (with lock-out), `POST /auth/signup`, `POST /auth/refresh`, `POST /auth/logout` (app-side only) |
| me (family) | `GET /me`, `POST /me/pin`, `GET /me/tests`, `POST /me/tests/claim`, `GET /me/tests/{id}`, `GET /me/notices`, `POST /me/notices/{id}/read`, `GET /me/purifiers` |
| device | `POST /device/tests`, `POST /device/calibrations`, `GET /device/package`, `POST /device/package/{id}/installed`, `POST /device/purifier/events` |
| tech | `GET /tech/sites`, `POST /tech/households`, `POST /tech/invitations` |
| lab | `POST /lab/results`, `POST /lab/results/{id}/verify` (two-person rule, queues a reassessment), `POST /lab/results/{id}/return` |
| worker | outbox worker: reassesses a test after a lab result is verified and adds a notice for each linked family |

---

## 6. Pending

This is the index of open tasks. The live status (who, in progress, done) is on the GitHub board;
the issue for each row has the same ID in its title. ⬜ means "not finished" here; when the issue is closed,
the leader moves the row to section 5.

### 6a. Set-up and team

| ID | Task | Owner | Status |
| --- | --- | --- | --- |
| S0 | Run `.github/setup/create_issues.py` for the team repository (labels, issues, board). Then close S1 and S2 there, which are already done | leader | ⬜ |
| S3 | Invite students as collaborators (Settings → Collaborators) | leader | ⬜ |
| S4 | Put real GitHub usernames in `.github/CODEOWNERS` | leader | ⬜ |
| S5 | Protect `main` (pull request, 1 approval, code owners, backend-ci). On a free personal account this is enforced only if the repo is public or moved to a free organization | leader | ⬜ |
| S6 | Each backend student: clone to `D:\smart-water`, follow `backend/README.md` until `/health/db` and the fake robot work | each student | ⬜ |
| S7 | Agree API contract v1 with the frontend group; frontend tells the backend its dev address for `CORS_ORIGINS` | both groups | ⬜ |
| S8 | Write and approve the real Tamil and Sinhala text for every message key (today they are `[TA] approved Tamil text pending ...` placeholders); load as a new message set | content owner + fluent reviewer | ⬜ |
| S9 | Give the firmware team a test device key and `scripts/fake_robot.py` as the signing reference | backend | ⬜ |
| S10 | Archive the old repository `darani06/FLOH2O-smart-water` (Settings → Archive) and its board, once the team repository has everything | leader | ⬜ |

### 6b. Backend features (stubs answer `501 NOT_IMPLEMENTED`; follow the recipe in the student guide)

| ID | Sprint | Endpoint or job | Status |
| --- | --- | --- | --- |
| B1 | 2 | Store the robot's own judgement as a DEVICE assessment (TODO in `device_service.upload_test`) | ⬜ |
| B2 | 2 | `GET /tech/sites/{site_id}/tests` | ⬜ |
| B3 | 2 | `GET /tech/tests/{test_id}` | ⬜ |
| B4 | 2 | `GET /tech/devices` | ⬜ |
| B5 | 2 | `GET /tech/calibrations/due` | ⬜ |
| B6 | 3 | `POST /tech/tests/{test_id}/link` (link in person) | ⬜ |
| B7 | 3 | `POST /tech/links/{id}/unlink` | ⬜ |
| B8 | 3 | `PUT /tech/tests/{test_id}/water-source` | ⬜ |
| B9 | 3 | `GET /me/tests/{test_id}/history` | ⬜ |
| B10 | 4 | `POST /tech/lab-samples` | ⬜ |
| B11 | 4 | `GET /lab/review-queue` | ⬜ |
| B12 | 4 | `GET /lab/samples` | ⬜ |
| B13 | 4 | `POST /lab/results/{id}/correct` | ⬜ |
| B14 | 4 | Lab plausibility checks before PENDING_REVIEW (TODO in `lab_service.submit`) | ⬜ |
| B15 | 5 | `TreatmentService.recommend` (steps written in `treatment_service.py`) | ⬜ |
| B16 | 5 | `GET /me/tests/{id}/treatment`, `GET .../questions`, `PUT .../answers` | ⬜ |
| B17 | 5 | Purifier alerts from readings (TODO in `device_service.purifier_event`) and `GET /tech/purifier-alerts` | ⬜ |
| B18 | 5 | Outbox NOTICE jobs: send push or SMS and record `delivery` | ⬜ |
| B19 | 6 | Admin: `GET/POST /admin/users`, `GET /admin/rule-sets`, `POST /admin/rule-sets/{v}/publish`, `POST /admin/packages`, `GET /admin/audit`, `GET /admin/dashboard` | ⬜ |
| B20 | 6 | Rule package content for the robot (limits, messages, treatment) in `GET /device/package` | ⬜ |
| B21 | later | Server-side logout (needs a `refresh_token` table: a migration) | ⬜ |
| B22 | later | Clean-up job for old rows in `device_nonce` | ⬜ |

### 6c. Other groups

| ID | Task | Owner | Status |
| --- | --- | --- | --- |
| F1 | Frontend: login, family results (my tests, test detail, claim, notices), technician screens | frontend | ⬜ |
| W1 | ESP32 firmware: readings, request signing, upload, offline queue | firmware | ⬜ |
| R1 | Real water-quality dataset from the Water Board (values differ by district) | team | ⬜ |

---

## 7. Daily commands (Windows, VS Code terminal)

```powershell
# every new terminal
cd D:\smart-water\backend
.\.venv\Scripts\Activate.ps1               # prompt must show (.venv)

# run the API, then open http://localhost:8000/docs
python -m uvicorn app.main:app --reload

# before every push
python -m pytest
python -m ruff check .

# play the robot (second terminal, API running)
python scripts/fake_robot.py --tds-high

# database changes
python -m alembic heads                    # exactly one head, after git pull
python -m alembic revision --autogenerate -m "what changed"
python -m alembic upgrade head
python -m alembic check
python -m scripts.compare_models           # readable list of differences, if check is not clean

# Git (from D:\smart-water)
git checkout main
git pull
git checkout -b be/short-name
git add -A
git status                                 # check: no .env, keys, .venv
git commit -m "feat(tech): what you did"
git push -u origin be/short-name           # then open a pull request on GitHub
```

Sample users for development (PINs are set on each laptop with `python -m scripts.set_dev_pin <user> <pin>`):
`family.nallur12` (HOUSEHOLD), `tech.kumar` (TECHNICIAN), `rev.nila` (LAB_REVIEWER).

---

## 8. Problems met and how they were fixed

| Problem (what you see) | Cause | Fix |
| --- | --- | --- |
| Files land in `D:\smart-water\smart-water-starter\` | Windows "Extract All" adds a folder | Move everything up one level, delete the empty folder |
| Terminal: "process in an untrusted workspace" | VS Code Restricted Mode | Manage Workspace Trust → Trust |
| `setup_dev.ps1 ... is not digitally signed` | Files from a downloaded zip are marked as from the internet | `Get-ChildItem -Path D:\smart-water -Recurse \| Unblock-File`, and once `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` |
| `'alembic' is not recognized` | Wrong folder or `.venv` not active | `cd D:\smart-water\backend` then `.\.venv\Scripts\Activate.ps1` |
| `Program 'alembic.exe' failed to run: An Application Control policy has blocked this file` | Windows 11 Smart App Control blocks unsigned `.exe` helpers | Use `python -m alembic ...` (same for uvicorn, pytest, ruff) |
| `DLL load failed while importing _row_cy: An Application Control policy has blocked this file` | Same, for SQLAlchemy's optional compiled files | `$env:DISABLE_SQLALCHEMY_CEXT = "1"` then `python -m pip install --force-reinstall --no-deps --no-binary sqlalchemy sqlalchemy`. If other packages get blocked too: turn Smart App Control off (permanent) or ask IT for company laptops |
| `alembic check` lists `add_fk` for every foreign key | SQL Server reports foreign keys differently from the models | Fixed in `app/db/migration_rules.py`: foreign keys are not compared |
| `/me/...` gives `401 UNAUTHENTICATED "Not logged in."` | Token pasted with a quote mark, or missing | Authorize → Logout, paste the token without quotes |
| `401 "Login has expired"` | Access tokens last 15 minutes | Log in again, or use `/auth/refresh` |
| `LOGIN_FAILED` for a sample user | Sample data has made-up PIN hashes | `python -m scripts.set_dev_pin <user> <pin>` |
| `git push`: `Repository not found` (repo exists) | Git signed in with a different GitHub account | `git remote set-url origin https://YOUR-USERNAME@github.com/NathaniaSofalas/Agile-Team-Project.git`, push again, sign in as yourself |
| SSMS diagram: error 15404 "Could not obtain information about Windows NT group/user" | Database owner is a domain account SQL Server cannot look up | `ALTER AUTHORIZATION ON DATABASE::smart_water TO sa;` |
| Insert fails with an error about `OUTPUT` clause and triggers | Model of a table with triggers is missing `"implicit_returning": False` | Add it to that model's `__table_args__` |
| `alembic upgrade` says there are multiple heads | Two students made migrations from the same parent | The later one sets `down_revision` to the other's revision id before merging |
| Messages show `[TA] approved Tamil text pending ...` | Sample message text is placeholders | Not a bug: task S8 |
| pytest warning about `httpx` / `starlette.testclient` deprecated | Comes from inside the libraries | Harmless; ignore |

---

## 9. Rules for AI assistants helping on this project

Give the assistant this file and say: *"Follow PROJECT_STATUS.md."* The assistant must:

1. Use **SQL Server (T-SQL) only**. Never MySQL syntax.
2. Keep the layers (router → service → repository) and put files in the folders in section 3.
3. Write **student-level code**: simple logic, one idea per line, plain-word comments, no advanced Python.
4. Never edit `sqlserver/migrations/V001-V004` or an applied Alembic migration. Database changes = model change + new Alembic migration, read and fixed by hand (CHECK constraints, triggers, filtered indexes, foreign keys).
5. Copy `"implicit_returning": False` for any table with triggers.
6. Use `session: SessionDep` in endpoints; never `session.commit()` in repositories or services.
7. Return errors as `AppError(code, message, status)`; never `{"error": ...}` with status 200.
8. Give Windows commands with `python -m ...`.
9. Never ask for, print or store passwords, tokens or `.env` content.
10. Write documents in plain, natural English.
11. Never edit this file inside a feature pull request; instead fill in the "For PROJECT_STATUS.md" part of
    the pull request template. Mention the task ID (e.g. B4) and the issue number.

---

## 10. History

- Nov 2026: Database designed (V001-V003), reviewed, fixed in V004. Data dictionary v2.2 and ER diagram v2.2 made. Switched from MySQL to SQL Server Developer edition.
- Nov 2026: API contract v1 draft. First backend starter (plain SQL).
- 2026-12-01: Decided to follow the standard procedure for learning: ORM entity models and Alembic migrations.
- 2026-12-02: Rule set: student-level code for all future work. Starter rebuilt with 46 one-file-per-table models, schemas, sessions, Alembic baseline. Guide updated.
- 2026-12-02: Leader's laptop set up and tested live end to end against SQL Server. Problems fixed: nested extract folder, workspace trust, unsigned script, Application Control (`python -m`, pure-Python SQLAlchemy), Alembic foreign-key comparison, GitHub account mix-up.
- 2026-12-02: Repository `darani06/FLOH2O-smart-water` created; first commit `377c2a4` pushed; backend-ci green.
- 2026-12-03: This status file added. READMEs and guide updated with the `python -m` commands and Windows fixes.
- 2026-12-03: Tracking decided: tasks live as GitHub Issues on the "FLOH2O board" (created by `.github/setup/create_issues.py`); this file is the memory, updated weekly by the leader only. Issue templates (Task, Problem) and a "Closes #" pull request template added.
- 2026-12-09: Moved to the team repository `NathaniaSofalas/Agile-Team-Project`: our project added beside the team's earlier files, which were left untouched; our `database/` folder renamed `sqlserver/` (Windows cannot hold the team's `Database` file and a `database` folder side by side); line-ending rules moved into `sqlserver/.gitattributes` and `backend/.gitattributes`, leaving the team's `.gitattributes` as it was; issues and board re-created there.
