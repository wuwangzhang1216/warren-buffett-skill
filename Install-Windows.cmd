@echo off
setlocal
powershell.exe -NoProfile -File "%~dp0install.ps1" %*
set "BUFFETT_EXIT=%ERRORLEVEL%"
echo.
if not "%BUFFETT_EXIT%"=="0" echo Installation did not complete. See INSTALL.md for the exact recovery steps.
pause
exit /b %BUFFETT_EXIT%

