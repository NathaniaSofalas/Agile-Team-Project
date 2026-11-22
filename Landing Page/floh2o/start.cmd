@echo off
setlocal
cd /d "%~dp0"
set "PATH=%~dp0.tools\node-v26.13.1-win-x64;%PATH%"
"%~dp0.tools\node-v26.13.1-win-x64\node.exe" server.mjs
if errorlevel 1 pause
