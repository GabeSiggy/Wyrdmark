@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" set "ENGINE=godot.exe"
"%ENGINE%" --version | findstr /B /L "4.8.stable" >nul
if errorlevel 1 (
 echo Install Godot 4.8 stable or put godot.exe on PATH.
 pause
 exit /b 1
)
"%ENGINE%" --headless --path . --import
if errorlevel 1 exit /b 1
echo 1. Start directly on Ring Street as the Knight in a disposable solo run
echo 2. Launch the game with Street Watch preselected for the Salt Court
choice /C 12 /N /M "Choose 1 or 2 "
if errorlevel 2 (
 "%ENGINE%" --path . -- --first-person --street-watch
) else (
 "%ENGINE%" --path . res://prototypes/street_watch/watch.tscn -- --first-person --class=barrow_knight --knight-contact --autotest=street_watch --explore-watch
)
