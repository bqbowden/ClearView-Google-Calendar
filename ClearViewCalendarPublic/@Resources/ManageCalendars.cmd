@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0ManageCalendars.ps1"
if errorlevel 1 (
 echo Calendar manager failed. Review the error above. Do not share private URLs.
 pause
)
