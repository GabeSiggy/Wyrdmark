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
rem Also after an update: the project has to be read again when this script is new to it.
findstr /c:"StillQueen" ".godot\global_script_class_cache.cfg" >nul 2>nul
if errorlevel 1 (
 "%ENGINE%" --headless --path . --import
 if errorlevel 1 goto failed
)
echo Wyrdmark - Queen Aerona, the last, rough boss fight for one player
echo You start at the edge of the dry lake, as if you had beaten three bosses, with the four-spell bar. Hold left click. Right click stops a cast.
echo Keys 1 to 4 are your spells, Shift moves you, P changes them. Walk onto the lake and she rises. When she raises her hand, the use key (shown on screen) spends an Hour.
set "EXTRA="
choice /c 1234567 /m "1 Stormcaller  2 Barrow Knight  3 Ogham Seer  4 Wreck Captain  5 Grief Binder  6 Stephen's Reiver  7 his two guns"
set "HERO=stormcaller"
if errorlevel 2 set "HERO=barrow_knight"
if errorlevel 3 set "HERO=ogham_seer"
if errorlevel 4 set "HERO=wreck_captain"
if errorlevel 5 set "HERO=grief_binder"
if errorlevel 6 set "HERO=stephens_reiver"
if errorlevel 7 set "EXTRA=--fury"
"%ENGINE%" --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere --at=queen --four-spells --first-person --class=%HERO% %EXTRA%
if not errorlevel 1 exit /b 0
:failed
pause
exit /b 1
