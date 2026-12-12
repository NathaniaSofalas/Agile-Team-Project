# One-time setup on Windows (run in the backend folder, in a PowerShell terminal in VS Code)
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements-dev.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env; Write-Host "Created .env - now put in your own values" }
New-Item -ItemType Directory -Force keys | Out-Null
Write-Host "Done. Start the API with:  python -m uvicorn app.main:app --reload"
