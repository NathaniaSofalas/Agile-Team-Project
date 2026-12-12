"""Create the labels, the 34 task issues and the project board on GitHub. Run it ONCE, from D:\\smart-water:

    python .github\\setup\\create_issues.py

Before the first run (once per laptop):
    winget install --id GitHub.cli        (then close and reopen the terminal)
    gh auth login                         (GitHub.com, HTTPS, sign in with an account that has write access)
    gh auth refresh -s project            (lets gh create the project board)

Running it twice is safe: labels are updated, and an issue whose title already exists is skipped.
"""
import json
import subprocess
import tempfile
from pathlib import Path

# The repository the issues go into
REPO = "NathaniaSofalas/Agile-Team-Project"
# The account that owns the board: the account you are signed in with in gh (see "gh auth status")
OWNER = "NathaniaSofalas"
BOARD_TITLE = "FLOH2O board"
DATA_FILE = Path(__file__).parent / "issues.json"


def gh(*args: str) -> str:
    """Run one gh command and return what it prints. Stops with the error if it fails."""
    result = subprocess.run(["gh", *args], capture_output=True, text=True, encoding="utf-8")
    if result.returncode != 0:
        raise SystemExit(f"gh {' '.join(args)}\nfailed: {result.stderr.strip()}")
    return result.stdout.strip()


def create_labels(labels: list[dict]) -> None:
    for label in labels:
        # --force updates the label if it already exists
        gh("label", "create", label["name"], "--repo", REPO, "--color", label["color"],
           "--description", label["description"], "--force")
        print("label:", label["name"])


def existing_issue_titles() -> list[str]:
    output = gh("issue", "list", "--repo", REPO, "--state", "all", "--limit", "300",
                "--json", "title", "--jq", ".[].title")
    return output.splitlines()


def find_or_create_board() -> str:
    """Return the number of the project board, creating it the first time."""
    output = gh("project", "list", "--owner", OWNER, "--format", "json",
                "--jq", f'.projects[] | select(.title == "{BOARD_TITLE}") | .number')
    if output:
        return output.splitlines()[0]
    number = gh("project", "create", "--owner", OWNER, "--title", BOARD_TITLE,
                "--format", "json", "--jq", ".number")
    print("created project board", number)

    # Linking shows the board in the repository's Projects tab. GitHub only allows it when the board
    # and the repository have the same owner, so a failure here is not a problem: the board still works.
    result = subprocess.run(["gh", "project", "link", number, "--owner", OWNER, "--repo", REPO],
                            capture_output=True, text=True, encoding="utf-8")
    if result.returncode != 0:
        print("note: board not linked to the repository (different owners). Share the board link with the team.")
    return number


def create_issue(issue: dict) -> str:
    """Create one issue and return its address. The body goes through a file,
    so quotes and new lines in it arrive exactly as written."""
    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as body_file:
        body_file.write(issue["body"])
        body_path = body_file.name

    labels = ",".join(issue["labels"])
    url = gh("issue", "create", "--repo", REPO, "--title", issue["title"],
             "--body-file", body_path, "--label", labels)
    Path(body_path).unlink()
    return url


def main() -> None:
    data = json.loads(DATA_FILE.read_text(encoding="utf-8"))

    create_labels(data["labels"])
    board = find_or_create_board()
    already_there = existing_issue_titles()

    for issue in data["issues"]:
        if issue["title"] in already_there:
            print("skip (exists):", issue["title"])
            continue
        url = create_issue(issue)
        gh("project", "item-add", board, "--owner", OWNER, "--url", url)
        print("created:", issue["title"], url)

    print(f"\nDone. Open https://github.com/users/{OWNER}/projects/{board} and switch the view to Board.")


if __name__ == "__main__":
    main()
