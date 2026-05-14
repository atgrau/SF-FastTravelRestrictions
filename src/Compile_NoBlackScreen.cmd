@echo off
set COMPILER=C:\Program Files (x86)\Steam\steamapps\common\Starfield\Tools\Papyrus Compiler\PapyrusCompiler.exe
set IMPORT=D:\Mods Starfield\Mods\SF-FastTravelRestrictions\src\Base;D:\Mods Starfield\Mods\SF-FastTravelRestrictions\src\Cassiopeia
set FLAGS=D:\Mods Starfield\Mods\SF-FastTravelRestrictions\src\Base\Starfield_Papyrus_Flags.flg
set OUTPUT=D:\Mods Starfield\Mods\SF-FastTravelRestrictions\output
set TMPDIR=%TEMP%\FTR_NoBlackScreen_Build

cd /d "%~dp0"
if not exist "%OUTPUT%" mkdir "%OUTPUT%"

:: The compiler requires filename == ScriptName. Use a temp copy named correctly.
if exist "%TMPDIR%" rmdir /S /Q "%TMPDIR%"
mkdir "%TMPDIR%"
copy /Y "FastTravelRestrictions_NoBlackScreen.psc" "%TMPDIR%\FastTravelRestrictions.psc" >nul

echo Compiling FastTravelRestrictions_NoBlackScreen.psc...
"%COMPILER%" "%TMPDIR%\FastTravelRestrictions.psc" -i="%IMPORT%;%TMPDIR%" -f="%FLAGS%" -o="%OUTPUT%"

rmdir /S /Q "%TMPDIR%"
echo.
