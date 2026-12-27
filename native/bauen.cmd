@echo off
rem Baut omg.dll mit Visual Studio 2022 oder den Build Tools 2019.
setlocal
set VC="C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat"
if not exist %VC% set VC="C:\Program Files (x86)\Microsoft Visual Studio\2019\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
call %VC% >nul
cd /d "%~dp0"
if not exist ..\game\native mkdir ..\game\native
if not exist obj mkdir obj
cl /nologo /utf-8 /std:c++17 /O2 /Oi /GL /EHsc /MT /LD /W3 /Foobj\ init.cpp population.cpp worldgen.cpp /link /LTCG /OUT:..\game\native\omg.dll /IMPLIB:obj\omg.lib || exit /b 1
echo fertig: game\native\omg.dll
