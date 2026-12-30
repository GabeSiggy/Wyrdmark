@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT set "GODOT=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=godot"
if not exist ".godot\global_script_class_cache.cfg" "%GODOT%" --headless --import
:choose
echo Wyrdmark - solo practice. Hold left click to attack. Close the game to change equipment.
echo 1 Hammer    2 Axe    3 Greatsword    4 Glaive    5 Leaf sword
echo 6 Captain   7 Stormcaller   8 Seer   9 Binder    Q Quit
echo M Hollow Moon poleaxe   T Thornwake greatsword
choice /c 123456789MTQ /n /m "Choose a loadout "
set "n=%errorlevel%"
if %n% GEQ 12 exit /b
if %n% EQU 0 exit /b
set "hero=barrow_knight"
set "weapon="
if %n%==1 set "weapon=--heavy=hammer"
if %n%==2 set "weapon=--heavy=axe"
if %n%==3 set "weapon=--heavy=sword"
if %n%==4 set "weapon=--heavy=glaive"
if %n%==6 set "hero=wreck_captain"
if %n%==7 set "hero=stormcaller"
if %n%==8 set "hero=ogham_seer"
if %n%==9 set "hero=grief_binder"
if %n%==10 set "weapon=--heavy=moon"
if %n%==11 set "weapon=--heavy=thorn"
"%GODOT%" --path . res://scenes/training_yard.tscn -- --autotest=action --practice --first-person --armory --knight-contact --wide-cuts --cast-gestures --impact-nod --class=%hero% %weapon%
if errorlevel 1 pause
goto choose
