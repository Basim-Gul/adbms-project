# Launch OERPS (PostgreSQL + Waitress + Cloudflare Public Tunnel)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Py = Join-Path $Root ".venv\Scripts\python.exe"
$Cf = Join-Path $Root ".venv\Scripts\cloudflared.exe"

& $Py (Join-Path $Root "scripts\start_pg.py")
Start-Process -FilePath $Py -ArgumentList "`"$(Join-Path $Root 'run.py')`"" -WindowStyle Minimized
Write-Host "Opening Cloudflare Quick Tunnel for http://127.0.0.1:5000 ..." -ForegroundColor Cyan
& $Cf tunnel --no-autoupdate --url http://127.0.0.1:5000
