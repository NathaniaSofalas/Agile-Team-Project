# Smart Water Intelligence (FLOH2O)

Rural water testing (ESP32 robot) and household purifier monitoring, with results and treatment advice for families.

| Folder | Owner | What is in it |
| --- | --- | --- |
| `backend/` | backend group | Python FastAPI API. Start with `backend/README.md` |
| `frontend/` | frontend group | The web app. It talks to the backend only through the API |
| `sqlserver/` | DBA | SQL Server scripts that build the database the first time, sample data, proof queries |
| everything else at the top level | the whole team | the team's earlier documents: diagrams, Figma wireframes, project scope, the landing page, the old MySQL notes. Kept exactly as they were |
| `docs/` | both groups | API contract, data dictionary, ER diagram, backend guide |
| `firmware/` | firmware team | ESP32 code (optional) |
| `PROJECT_STATUS.md` | group leader | the project's memory: done, pending, folders, decisions, fixes |

**Start with `PROJECT_STATUS.md`:** what is done, what is left, which folders matter, and how every problem
so far was fixed. Tasks live as GitHub Issues on the "FLOH2O board"; pick one, and say `Closes #<number>` in
your pull request. Only the group leader edits `PROJECT_STATUS.md` (weekly), so it never causes conflicts.

Each group works only in its own folder, so the two groups never change the same file. That is what keeps
Git conflicts away. The only thing the groups share is the API contract in `docs/`.

## Put it on your laptop

Keep the project outside OneDrive, Desktop and Documents (OneDrive sync breaks the `.git` folder).
For example `D:\smart-water` or `C:\Projects\smart-water`.

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
git config --global core.autocrlf true        # Windows: keep line endings sane
git clone https://github.com/NathaniaSofalas/Agile-Team-Project.git D:\smart-water
```

## Starting the repository (group leader, once)

In the project folder (e.g. `D:\smart-water`):

```bash
git init -b main
git add .
git status                                    # check: no .env, no keys, no .venv in the list
git commit -m "chore: project skeleton (backend, frontend, database, docs)"
git remote add origin https://github.com/<your-org>/smart-water.git
git push -u origin main
```

Then on GitHub:
1. Create two teams (Organization > Teams): backend-team and frontend-team. Add the students.
2. Put the real team names and your username in `.github/CODEOWNERS`.
3. Settings > Branches > add a rule for `main`: require a pull request, 1 approval, review from Code Owners,
   and the CI checks to pass.

## Branches

One shared branch, `main`. Everyone else works on short branches named by group:

| Group | Example branch |
| --- | --- |
| backend | `be/auth-login`, `be/device-upload` |
| frontend | `fe/login-page`, `fe/family-results` |
| database | `db/add-preferred-language` |

## Daily loop

```bash
git checkout main
git pull
git checkout -b be/tech-link-in-person
# ... write the code and a test ...
python -m pytest; python -m ruff check .       # inside backend/
git add -A
git status                                     # check what you are about to commit
git commit -m "feat(tech): link a test to a household in person"
git push -u origin be/tech-link-in-person
# open a pull request into main, write "Closes #<issue number>", fill in the template, ask one teammate to review
```

On a branch that lives more than a day, bring in your teammates' work every morning:
`git checkout main && git pull && git checkout - && git merge main`.

**Commit messages:** start with `feat:`, `fix:`, `test:`, `docs:`, `refactor:` or `chore:`, then a short plain sentence.

## Rules that prevent conflicts

- Each group changes only its own folder. CODEOWNERS makes GitHub enforce it.
- Two students never work on the same file in the same week. Split work by router or service.
- Keep branches small: one feature, merged within a day or two.
- Don't reformat or rename whole files without telling your group.
- Only the frontend group changes `package-lock.json`; only the backend group changes `requirements.txt`.
- Before making an Alembic migration, pull `main` and run `python -m alembic heads`. There must be exactly one head.
- An API change starts as a pull request on the API contract that both groups approve.

**Never commit:** `.env`, passwords, `backend/keys/`, `.venv/`, `node_modules/`, database backups. `.gitignore`
blocks them, but check `git status` before every commit. If a secret is pushed by mistake, change the password
at once. Deleting the commit is not enough.
