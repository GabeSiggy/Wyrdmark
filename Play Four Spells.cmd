@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if defined GODOT set "ENGINE=%GODOT%"
if not exist "%ENGINE%" set "ENGINE=%~dp0Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" (
 echo Godot 4.8 required. Set GODOT to the full executable path.
 pause
 exit /b 1
)
if not exist ".godot\global_script_class_cache.cfg" (
 "%ENGINE%" --headless --path . --import
 if errorlevel 1 goto failed
)
echo Wyrdmark - four spells and a movement ability (trial)
echo Hold left click. Right click stops a cast. Keys 1 to 4 are your spells, Shift moves you, P changes them.
choice /c 12345 /m "1 Stormcaller  2 Barrow Knight  3 Ogham Seer  4 Wreck Captain  5 Grief Binder"
set "HERO=stormcaller"
if errorlevel 2 set "HERO=barrow_knight"
if errorlevel 3 set "HERO=ogham_seer"
if errorlevel 4 set "HERO=wreck_captain"
if errorlevel 5 set "HERO=grief_binder"
"%ENGINE%" --path . res://scenes/training_yard.tscn -- --autotest=action --practice --four-spells --first-person --class=%HERO%
if not errorlevel 1 exit /b 0
:failed
pause
exit /b 1
