@echo off
rem Builds output\FastTravelRestrictions.esm (localized Small Master) and
rem output\Strings (en + one language per loc\<lang>.txt). See Localize.ps1.
rem Close the Creation Kit and the game first. Run Pack.cmd afterwards.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Localize.ps1" %*
if errorlevel 1 (
  echo ERROR: localization failed.
  pause
  exit /b 1
)
