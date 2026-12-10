@echo off
setlocal
REM A lancer en administrateur. Respecte la politique en vigueur.
powershell.exe -NoProfile -File "%~dp0Start-ITCyberToolkit.ps1"
pause
