@echo off
rem Builds "FastTravelRestrictions - Main.ba2": the compiled script and the
rem string tables from Localize.cmd (Strings\*.*STRINGS).
rem A separate "<plugin> - Localization.ba2" is NOT loaded by the game.
set ARCHIVE2=C:\Program Files (x86)\Steam\steamapps\common\Starfield\Tools\Archive2\Archive2.exe
set ROOT=D:\Mods Starfield\Mods\SF-FastTravelRestrictions
set PEX=%ROOT%\output\FastTravelRestrictions.pex
set STRINGS=%ROOT%\output\Strings
set STAGING=%ROOT%\output\staging
set MAIN_BA2=%ROOT%\output\FastTravelRestrictions - Main.ba2

cd /d "%~dp0"

if not exist "%PEX%" (
  echo ERROR: FastTravelRestrictions.pex not found. Run Compile.cmd first.
  pause
  exit /b 1
)

echo Packing Main BA2...
if exist "%STAGING%" rmdir /s /q "%STAGING%"
mkdir "%STAGING%\Scripts"
copy /y "%PEX%" "%STAGING%\Scripts\" >nul
if exist "%STRINGS%\*.*strings" (
  mkdir "%STAGING%\Strings"
  copy /y "%STRINGS%\*.*strings" "%STAGING%\Strings\" >nul
) else (
  echo WARNING: no string tables in "%STRINGS%". Run Localize.cmd first.
)
rem Uncompressed: the game reads DLSTRINGS/ILSTRINGS on demand, which fails
rem ("LOOKUP FAILED!") on compressed entries.
"%ARCHIVE2%" "%STAGING%" -create="%MAIN_BA2%" -root="%STAGING%" -compression=None -quiet
rmdir /s /q "%STAGING%"

echo Done.
