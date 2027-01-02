@echo off
setlocal
cd /d "%~dp0..\.."
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if defined GODOT set "ENGINE=%GODOT%"
if not exist "%ENGINE%" set "ENGINE=%CD%\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" (
 echo Godot 4.8 required. Set GODOT to the full executable path.
 pause
 exit /b 1
)
if not exist ".godot\global_script_class_cache.cfg" (
 "%ENGINE%" --headless --path . --import
 if errorlevel 1 goto failed
)
set "OUT=%TEMP%\LanternQuay-%RANDOM%"
mkdir "%OUT%"
for %%V in (before after) do (
 call :run %%V
 if errorlevel 1 goto failed
)
echo Results in "%OUT%"
start "" "%OUT%"
pause
exit /b 0
:run
set "FLAG="
if "%1"=="before" set "FLAG=--quay-baseline"
"%ENGINE%" --path . --windowed --resolution 1920x1080 --disable-vsync --log-file "%OUT%\%1.log" res://scenes/salt_court.tscn -- --class=stormcaller --first-person --start=shingle --autotest=quay --bench "--out=%OUT%\%1" %FLAG%
if errorlevel 1 exit /b 1
findstr /b /c:"GPU " /c:"QUAY " "%OUT%\%1.log"
if not exist "%OUT%\%1\5.png" exit /b 1
exit /b 0
:failed
echo Capture failed. Check the logs.
pause
exit /b 1
