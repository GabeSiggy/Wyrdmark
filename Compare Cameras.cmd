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
echo Wyrdmark - 90 second camera comparison
echo Solo practice. Use WASD, Space, Esc and left click.
echo Follow the prompts. Stop whenever you feel uncomfortable.
echo When finished, press X to switch view and Enter to repeat.
choice /c 12 /m "Choose your starting view. 1 First person  2 Third person"
set "VIEW=--first-person"
if errorlevel 2 set "VIEW=--third-person"
"%ENGINE%" --path . --windowed --resolution 1440x810 res://scenes/training_yard.tscn -- --autotest=eye_route --class=barrow_knight --drive %VIEW%
if not errorlevel 1 exit /b 0
:failed
pause
exit /b 1
