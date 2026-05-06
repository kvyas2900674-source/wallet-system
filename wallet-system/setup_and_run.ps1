param()
$ErrorActionPreference = "Continue"

$MYSQL_BIN = "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
$SQL_FILE  = Join-Path $PSScriptRoot "database\wallet_system.sql"
$CONFIG    = Join-Path $PSScriptRoot "backend\config.py"
$APP       = Join-Path $PSScriptRoot "backend\app.py"

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  WalletX - Setup and Run" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Get MySQL root password
$dbUser   = "root"
$plainPass = "Root"

# Step 2: Test connection
Write-Host ""
Write-Host "[1/4] Testing MySQL connection..." -ForegroundColor Yellow
$testOut = & "$MYSQL_BIN" -u $dbUser "--password=$plainPass" --connect-timeout=5 -e "SELECT 1 AS ok;" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "FAILED: MySQL connection failed. Check your password." -ForegroundColor Red
    Write-Host $testOut
    exit 1
}
Write-Host "OK: MySQL connection successful." -ForegroundColor Green

# Step 3: Load SQL file using cmd /c for stdin redirect
Write-Host ""
Write-Host "[2/4] Loading wallet_system.sql ..." -ForegroundColor Yellow
$mysqlArgs = "-u $dbUser --password=$plainPass --default-character-set=utf8mb4"
$importCmd = "`"$MYSQL_BIN`" -u $dbUser `"--password=$plainPass`" --default-character-set=utf8mb4 < `"$SQL_FILE`""
cmd /c $importCmd 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "FAILED: SQL import failed." -ForegroundColor Red
    exit 1
}
Write-Host "OK: Database wallet_system created with all 6 tables." -ForegroundColor Green

# Verify tables
Write-Host ""
Write-Host "   Tables in wallet_system:" -ForegroundColor Gray
$tables = & "$MYSQL_BIN" -u $dbUser "--password=$plainPass" wallet_system --silent -e "SHOW TABLES;" 2>&1
$tables | ForEach-Object { Write-Host "     - $_" -ForegroundColor Gray }

# Step 4: Patch config.py
Write-Host ""
Write-Host "[3/4] Updating backend/config.py ..." -ForegroundColor Yellow
$safePass = $plainPass -replace '"', '\"'
$cfg = "# config.py`nDB_HOST     = `"localhost`"`nDB_USER     = `"root`"`nDB_PASSWORD = `"$safePass`"`nDB_NAME     = `"wallet_system`"`nDB_PORT     = 3306`n"
[System.IO.File]::WriteAllText($CONFIG, $cfg, [System.Text.Encoding]::UTF8)
Write-Host "OK: config.py updated." -ForegroundColor Green

# Step 5: Open frontend and start Flask
Write-Host ""
Write-Host "[4/4] Opening frontend in browser..." -ForegroundColor Yellow
Start-Process $( Join-Path $PSScriptRoot "frontend\index.html" )
Write-Host "OK: Frontend opened." -ForegroundColor Green

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Starting Flask on http://localhost:5000" -ForegroundColor Cyan
Write-Host "  Press Ctrl+C to stop the server" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

Set-Location ( Join-Path $PSScriptRoot "backend" )
python app.py
