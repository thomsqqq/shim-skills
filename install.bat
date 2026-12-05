@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul
title SHIM - INSTALL
cd /d "%~dp0"

echo ============================================
echo   SHIM - installation
echo ============================================
echo.

:: ---------------------------------------------------------------------------
:: Optional flag: --with-style or /style  -> set defaultOutputStyle = shim
:: ---------------------------------------------------------------------------
set "WITHSTYLE="
if /i "%~1"=="/style"       set "WITHSTYLE=-WithStyle"
if /i "%~1"=="--with-style" set "WITHSTYLE=-WithStyle"

:: ---------------------------------------------------------------------------
:: 1. PowerShell check
:: ---------------------------------------------------------------------------
echo [1/6] Checking PowerShell...
where powershell >nul 2>&1
if %errorlevel% neq 0 (
  echo.
  echo [error] powershell.exe not found on PATH.
  echo         SHIM requires PowerShell 5+ (built-in on Windows 10/11).
  pause & exit /b 1
)
echo        PowerShell found.

:: ---------------------------------------------------------------------------
:: 2. Repo self-check
:: ---------------------------------------------------------------------------
echo [2/6] Checking repo layout...
if not exist "tools\install.ps1" (
  echo.
  echo [error] tools\install.ps1 is missing.
  echo         Run install.bat from the repo folder (next to tools\, skills\, hooks\).
  pause & exit /b 1
)
if not exist "persona\core.md" (
  echo.
  echo [error] persona\core.md is missing.
  echo         The repo is incomplete. Re-clone or re-download the archive.
  pause & exit /b 1
)
echo        Repo layout OK.

:: ---------------------------------------------------------------------------
:: 3. Regenerate persona surfaces (build.ps1 is called by install.ps1 itself)
:: 4. Copy skills / hooks / commands / output-style
:: 5. Merge CLAUDE.md fragment
:: 6. Register hooks in settings.json + optional output-style + doctor verify
:: ---------------------------------------------------------------------------
echo [3/6] Running installer...
echo.
powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "tools\install.ps1" %WITHSTYLE%
set "RC=%ERRORLEVEL%"
echo.

if not "%RC%"=="0" (
  echo ============================================
  echo   Installation FAILED (exit code %RC%).
  echo   See the output above for the failing step.
  echo   Try running install.bat as Administrator.
  echo ============================================
  echo.
  pause
  exit /b %RC%
)

echo ============================================
echo   SHIM installed successfully.
echo ============================================
echo.
echo   Next steps:
echo     1. Close every Claude Code / Claude Desktop window.
echo     2. Re-open Claude Code.
echo     3. Type 'yo' in a fresh session.
echo     4. The first line of the reply must be [SHIM].
echo.
echo   Optional hardest pin (per-session):
echo       /output-style shim
echo.
echo   To remove everything later:
echo       uninstall.bat
echo.
pause
endlocal
exit /b 0
