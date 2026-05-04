@echo off
set COMPILER=C:\Program Files (x86)\Steam\steamapps\common\Starfield\Tools\Papyrus Compiler\PapyrusCompiler.exe
set IMPORT=D:\Mods Starfield\Mods\SF-FastTravelRestrictions\src\Base
set FLAGS=D:\Mods Starfield\Mods\SF-FastTravelRestrictions\src\Base\Starfield_Papyrus_Flags.flg
set OUTPUT=D:\Mods Starfield\Mods\SF-FastTravelRestrictions\output

cd /d "%~dp0"
if not exist "%OUTPUT%" mkdir "%OUTPUT%"
echo Compilando FastTravelRestrictions.psc...
"%COMPILER%" "FastTravelRestrictions.psc" -i="%IMPORT%" -f="%FLAGS%" -o="%OUTPUT%"
echo.
