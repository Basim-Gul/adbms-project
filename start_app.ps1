# One-command launcher for OERPS (PostgreSQL + Flask)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Py = Join-Path $Root ".venv\Scripts\python.exe"

& $Py (Join-Path $Root "scripts\start_pg.py")
Write-Host "Starting OERPS Flask server at http://127.0.0.1:5000 ..." -ForegroundColor Green
& $Py (Join-Path $Root "run.py")
