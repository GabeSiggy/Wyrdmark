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
findstr /c:"Dorcha" ".godot\global_script_class_cache.cfg" >nul 2>nul
if errorlevel 1 (
 "%ENGINE%" --headless --path . --import
 if errorlevel 1 goto failed
)
echo Wyrdmark - Dorcha, the Black Mare, a rough boss fight for one player
echo You start on the path to her room. Walk in and she notices you.
echo When her mane has you, she runs where you look: into a standing stone. Hold back to get off.
set "HERO=barrow_knight"
choice /c 12345 /m "1 Barrow Knight  2 Stormcaller  3 Ogham Seer  4 Wreck Captain  5 Grief Binder"
if errorlevel 2 set "HERO=stormcaller"
if errorlevel 3 set "HERO=ogham_seer"
if errorlevel 4 set "HERO=wreck_captain"
if errorlevel 5 set "HERO=grief_binder"
"%ENGINE%" --path . res://prototypes/wispmire/marsh.tscn -- --autotest=marsh --first-person --at=gallop --class=%HERO%
if not errorlevel 1 exit /b 0
:failed
pause
exit /b 1
