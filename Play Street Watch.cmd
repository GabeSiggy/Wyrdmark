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
echo Combined weapon preview on Ring Street - disposable solo run
echo 3. Hammer Knight   4. Stormcaller   5. Ogham Seer   6. Wreck Captain
echo Blue gear comparison - same Ring Street start, solo only
echo 7. Original Stormcaller   8. Revised Stormcaller and shorter fights
echo 9. Original Stormcaller with shorter fights only
choice /C 123456789 /N /M "Choose 1 to 9 "
set "pick=%errorlevel%"
if %pick% GTR 9 exit /b 1
if %pick% LSS 1 exit /b 1
if %pick% EQU 3 set "kit=--class=barrow_knight --knight-contact --heavy=hammer --wide-cuts --impact-nod"
if %pick% EQU 4 set "kit=--class=stormcaller"
if %pick% EQU 5 set "kit=--class=ogham_seer"
if %pick% EQU 6 set "kit=--class=wreck_captain"
if %pick% EQU 7 set "kit=--class=stormcaller --street-trial"
if %pick% EQU 8 set "kit=--class=stormcaller --street-trial --storm-tempo"
if %pick% EQU 9 set "kit=--class=stormcaller --street-trial --short-packs"
if %pick% GEQ 3 (
 "%ENGINE%" --path . res://prototypes/street_watch/watch.tscn -- --first-person --armory --cast-gestures %kit% --autotest=street_watch --explore-watch
 exit /b
)
if %pick% EQU 2 (
 "%ENGINE%" --path . -- --first-person --street-watch
) else (
 "%ENGINE%" --path . res://prototypes/street_watch/watch.tscn -- --first-person --class=barrow_knight --knight-contact --autotest=street_watch --explore-watch
)
