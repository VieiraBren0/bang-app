@echo off
cd /d "%~dp0"
set TEST_MODE=1
node server/server.js
pause
