@echo off
set ARCHIVE2=C:\Program Files (x86)\Steam\steamapps\common\Starfield\Tools\Archive2\Archive2.exe
set PEX=D:\Mods Starfield\Mods\SF-FastTravelRestrictions\output\FastTravelRestrictions.pex
set STAGING=D:\Mods Starfield\Mods\SF-FastTravelRestrictions\output\staging\Scripts
set BA2=D:\Mods Starfield\Mods\SF-FastTravelRestrictions\output\FastTravelRestrictions - Main.ba2

cd /d "%~dp0"

if not exist "%PEX%" (
  echo ERROR: FastTravelRestrictions.pex no encontrado. Compila primero.
  pause
  exit /b 1
)

if exist "%STAGING%" rmdir /s /q "%STAGING%"
mkdir "%STAGING%"
copy /y "%PEX%" "%STAGING%\" >nul

echo Empaquetando BA2...
"%ARCHIVE2%" "D:\Mods Starfield\Mods\SF-FastTravelRestrictions\output\staging" -create="%BA2%" -root="D:\Mods Starfield\Mods\SF-FastTravelRestrictions\output\staging"

rmdir /s /q "D:\Mods Starfield\Mods\SF-FastTravelRestrictions\output\staging"

echo.
