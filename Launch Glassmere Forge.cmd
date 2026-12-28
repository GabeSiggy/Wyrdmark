@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if exist "%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
if not exist "%ENGINE%" set "ENGINE=godot.exe"
"%ENGINE%" --version | findstr /B /L "4.8.stable" >nul
if errorlevel 1 (
 echo Install Godot 4.8 stable or put godot.exe on PATH.
 pause
 exit /b 1
)
if not exist "override.cfg" copy /-Y "tools\creative\workshop-profile.example" "override.cfg" >nul
if not exist "override.cfg" exit /b 1
echo Checking assets. The first import can take a few minutes.
"%ENGINE%" --headless --path . --import
if errorlevel 1 (
 pause
 exit /b 1
)
set "VERIFY="
if /i "%~1"=="check" set "VERIFY=--verify-forge"
"%ENGINE%" --path . --windowed --resolution 1440x810 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=glassmere %VERIFY%
if errorlevel 1 pause
