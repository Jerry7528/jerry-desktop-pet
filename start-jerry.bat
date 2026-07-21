@echo off
setlocal
start "Codex Jerry Pet" powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File "%~dp0JerryCodexPet.ps1"
endlocal
