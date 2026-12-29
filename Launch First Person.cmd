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
echo First-person Training Yard - separate test saves
echo X changes view. V frees the cursor. Esc opens Camera settings.
echo F6 then 6 opens the Great Sluice trial for the host.
choice /c 12345 /m "1 Knight  2 Stormcaller  3 Wreck Captain  4 Seer  5 Binder"
set "HERO=barrow_knight"
if errorlevel 2 set "HERO=stormcaller"
if errorlevel 3 set "HERO=wreck_captain"
if errorlevel 4 set "HERO=ogham_seer"
if errorlevel 5 set "HERO=grief_binder"
"%ENGINE%" --path . --windowed --resolution 1440x810 res://scenes/training_yard.tscn -- --autotest=workshop --class=%HERO% --first-person --knight-contact
if not errorlevel 1 exit /b 0
:failed
pause
exit /b 1
