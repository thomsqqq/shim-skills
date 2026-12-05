@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul
title SHIM - UNINSTALL
cd /d "%~dp0"

echo ============================================
echo   SHIM - uninstallation
echo ============================================
echo.
echo   This removes every SHIM skill, hook, command,
echo   output-style and the CLAUDE.md memory block
echo   from %%USERPROFILE%%\.claude
echo.
echo   The repo folder itself will NOT be touched.
echo.

:: ---------------------------------------------------------------------------
:: Confirmation (any key proceeds, close window to cancel)
:: ---------------------------------------------------------------------------
echo   Press any key to confirm, or close this window to cancel.
pause >nul

:: ---------------------------------------------------------------------------
:: 1. PowerShell check
:: ---------------------------------------------------------------------------
echo [1/2] Checking PowerShell...
where powershell >nul 2>&1
if %errorlevel% neq 0 (
  echo.
  echo [error] powershell.exe not found on PATH.
  pause & exit /b 1
)
echo        PowerShell found.

:: ---------------------------------------------------------------------------
:: 2. Run the uninstaller
:: ---------------------------------------------------------------------------
echo [2/2] Running uninstaller...
echo.
if not exist "tools\uninstall.ps1" (
  echo [error] tools\uninstall.ps1 is missing.
  echo         Run uninstall.bat from the repo folder.
  pause & exit /b 1
)

powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "tools\uninstall.ps1"
set "RC=%ERRORLEVEL%"
echo.

if not "%RC%"=="0" (
  echo ============================================
  echo   Uninstall FAILED (exit code %RC%).
  echo   See the output above.
  echo ============================================
  echo.
  pause
  exit /b %RC%
)

echo ============================================
echo   SHIM fully removed.
echo ============================================
echo.
echo   Everything SHIM-related was removed from %%USERPROFILE%%\.claude
echo   Close and reopen Claude Code for the change to take effect.
echo.
pause
endlocal
exit /b 0
