@echo off
rem Builds build\FastTravelRestrictions.dll (optional SFSE plugin)
setlocal
cd /d "%~dp0"
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
for /f "usebackq delims=" %%i in (`"%VSWHERE%" -latest -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VS=%%i"
if not defined VS echo Visual Studio with C++ not found & exit /b 1
call "%VS%\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1

if not exist build mkdir build
rc /nologo /fo build\version.res src\version.rc || exit /b 1
cl /nologo /std:c++20 /utf-8 /EHsc /O2 /MT /W4 /LD /DNOMINMAX /DWIN32_LEAN_AND_MEAN src\main.cpp /Fobuild\ /Febuild\FastTravelRestrictions.dll /link build\version.res shell32.lib ole32.lib || exit /b 1
