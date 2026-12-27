@echo off
setlocal DisableDelayedExpansion
rem Eigener Datenordner für die Titelvorschau. Echte Spielstände bleiben unberührt.
if "%GODOT%"=="" set "GODOT=F:\Projects\_engine\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (echo Godot 4.8 nicht gefunden: %GODOT% & pause & exit /b 1)
set "OMG_DATA=%~dp0proben\titel"
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" (
    start "" /wait "%GODOT%" --headless --path "%~dp0game" --import
    if errorlevel 1 exit /b 1
)
if /i "%~1"=="studio" (
    start "" "%GODOT%" --path "%~dp0game" res://tools/title_studio.tscn
) else if /i "%~1"=="export" (
    start "" "%GODOT%" --path "%~dp0game" res://tools/seal_export.tscn
) else if /i "%~1"=="dorf" (
    set "OMG_DATA=%~dp0proben\dorf"
    start "" "%GODOT%" --path "%~dp0game" -- play
) else if /i "%~1"=="menu" (
    start "" "%GODOT%" --path "%~dp0game" -- menu
) else (
    start "" "%GODOT%" --path "%~dp0game" -- intro
)
