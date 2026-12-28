@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if defined GODOT set "ENGINE=%GODOT%"
if not exist "%ENGINE%" set "ENGINE=%~dp0Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" (
 echo Set GODOT to the full path of Godot 4.8 or put its executable next to this launcher.
 pause
 exit /b 1
)
if not exist ".godot\global_script_class_cache.cfg" (
 echo First launch. Importing Wyrdmark assets...
 "%ENGINE%" --headless --path . --import
 if errorlevel 1 goto failed
)
echo Glassmere practice - press O to form a party in the yard, then the host presses F12.
choice /c 123 /m "1 Stormcaller   2 Barrow Knight   3 Ogham Seer"
set "HERO=stormcaller"
if errorlevel 2 set "HERO=barrow_knight"
if errorlevel 3 set "HERO=ogham_seer"
"%ENGINE%" --path . --windowed --resolution 1440x810 res://scenes/training_yard.tscn -- --autotest=workshop --class=%HERO%
if not errorlevel 1 exit /b 0
:failed
pause
exit /b 1
