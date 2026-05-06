@echo off
cd /d "%~dp0"

echo ============================================
echo   Starting WalletX (Without resetting data)
echo ============================================
echo.

echo [1/2] Opening Frontend in your web browser...
start "" "frontend\index.html"

echo [2/2] Starting Flask Backend on http://localhost:5000...
echo Press Ctrl+C in this window to stop the server when done.
echo.
cd backend
python app.py

pause
