@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if exist "%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
if not exist "%ENGINE%" set "ENGINE=godot.exe"
"%ENGINE%" --version | findstr /B /L "4.8.stable" >nul
if errorlevel 1 (
 echo Godot 4.8 stable required. Add godot.exe to PATH or use the Downloads location.
 pause
 exit /b 1
)
if not exist "override.cfg" copy /-Y "tools\creative\workshop-profile.example" "override.cfg" >nul
if not exist "override.cfg" exit /b 1
echo Checking assets. First launch can take several minutes.
"%ENGINE%" --headless --path . --import
if errorlevel 1 goto failed
echo 1 Wreck Captain    2 Grief Binder    3 Barrow Knight    4 Ogham Seer    5 Stormcaller
echo 6 Watch the slam, dodge and sweep
echo 7 Watch the reverse grip comparison
choice /c 1234567 /n
set "PICK=%ERRORLEVEL%"
set "MODE=--practice"
if "%PICK%"=="6" set "MODE=--film"
if "%PICK%"=="7" set "MODE=--film --reverse-edge"
set "HERO=wreck_captain"
if "%PICK%"=="2" set "HERO=grief_binder"
if "%PICK%"=="3" set "HERO=barrow_knight"
if "%PICK%"=="4" set "HERO=ogham_seer"
if "%PICK%"=="5" set "HERO=stormcaller"
if "%PICK%"=="6" set "HERO=wreck_captain"
"%ENGINE%" --path . res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --autotest=lockkeeper --class=%HERO% %MODE%
if not errorlevel 1 exit /b 0
:failed
echo Check the console for errors.
pause
exit /b 1
