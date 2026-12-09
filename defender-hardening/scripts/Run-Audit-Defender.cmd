@echo off
setlocal
REM Run from an elevated Command Prompt; respects execution policy.
powershell.exe -NoLogo -NoProfile -File "%~dp0Audit-Defender.ps1" -OpenReport
set "rc=%errorlevel%"
echo Exit code: %rc%
pause
exit /b %rc%
