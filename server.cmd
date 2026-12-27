@echo off
rem Eigenstaendiger Server ohne Bild. Beispiel: server.cmd port=27420 pass=geheim people=200
rem Befehle im Fenster: save, stop, net, kick NUMMER, weather rain, help
if "%GODOT%"=="" set "GODOT=F:\Projects\_engine\Godot_v4.8-stable_win64_console.exe"
"%GODOT%" --headless --path "%~dp0game" -- server=1 %*
