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
echo Sunken City street study - first person, separate test profile
echo Enemies and HUD are hidden for the art review. X changes view.
choice /c 12 /m "1 Fish market and vigil  2 Bookbinder and fallen pilgrim"
if errorlevel 2 (set "START=archive") else (set "START=market")
"%ENGINE%" --path . --windowed --resolution 1440x810 res://prototypes/street_life/streets.tscn -- --autotest=street_walk --class=barrow_knight --first-person --knight-contact --start=shingle --explore-streets --take=%START%
if not errorlevel 1 exit /b 0
:failed
pause
exit /b 1
