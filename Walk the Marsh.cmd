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
findstr /c:"MarshNumbers" ".godot\global_script_class_cache.cfg" >nul 2>nul
if errorlevel 1 (
 "%ENGINE%" --headless --path . --import
 if errorlevel 1 goto failed
)
echo Wyrdmark - Wispmire opened up, a rough marsh for one player
echo Light the dead lamps with the interact key. Any three great lights raise the hill.
set "HERO=barrow_knight"
choice /c 12345 /m "1 Barrow Knight  2 Stormcaller  3 Ogham Seer  4 Wreck Captain  5 Grief Binder"
if errorlevel 2 set "HERO=stormcaller"
if errorlevel 3 set "HERO=ogham_seer"
if errorlevel 4 set "HERO=wreck_captain"
if errorlevel 5 set "HERO=grief_binder"
set "START=landing"
choice /c 123456 /m "Begin at  1 the ferry  2 Old Lanthorn  3 Fiachra  4 the Leaning Tower  5 the hill, three lights burning  6 Dorcha"
if errorlevel 2 set "START=ring"
if errorlevel 3 set "START=king"
if errorlevel 4 set "START=tower"
if errorlevel 5 set "START=hill"
if errorlevel 6 set "START=gallop"
"%ENGINE%" --path . res://prototypes/wispmire/marsh.tscn -- --autotest=marsh --first-person --at=%START% --class=%HERO%
if not errorlevel 1 exit /b 0
:failed
pause
exit /b 1
