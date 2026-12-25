@echo off
rem Port Alder Mini - single-player launcher (double-click). Windows PowerShell 5.1.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0play_port_alder.ps1" %*
if errorlevel 1 pause

