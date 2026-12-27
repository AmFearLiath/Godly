@echo off
rem Startet das Spiel. GODOT kann auf eine andere Godot-4.8-Datei zeigen.
if "%GODOT%"=="" set "GODOT=F:\Projects\_engine\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (echo Godot 4.8 nicht gefunden: %GODOT% & pause & exit /b 1)
start "" "%GODOT%" --path "%~dp0game" %*
