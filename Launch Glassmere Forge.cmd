@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" (
 echo Godot 4.8 was not found. See tools\creative\README.md.
 pause
 exit /b 1
)
if not exist "override.cfg" (
 echo This launcher needs the dedicated workshop checkout. See tools\creative\README.md.
 pause
 exit /b 1
)
set "VERIFY="
if /i "%~1"=="check" set "VERIFY=--verify-forge"
"%ENGINE%" --path . --windowed --resolution 1440x810 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=glassmere %VERIFY%
if errorlevel 1 pause
