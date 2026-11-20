@echo off
cd /d "%~dp0"
where node >nul 2>nul
if errorlevel 1 (
  echo Pantry Plan needs Node.js 20 or newer. Install it from https://nodejs.org and reopen this file.
  pause
  exit /b 1
)
node scripts\open-app.js
if errorlevel 1 pause
