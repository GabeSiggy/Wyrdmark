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
echo R Relic Armory - 29 loadouts and rotating gallery
echo L Locksplitter lighting study
choice /c 123456789MTQRL /n /m "Choose a loadout "
set "n=%errorlevel%"
if %n%==14 goto materials
if %n%==13 goto relics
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

:materials
echo A Original   B Clean   C Worn   Q Back
choice /c ABCQ /n /m "Choose a finish "
set "mode=%errorlevel%"
if %mode% GEQ 4 goto choose
set "finish="
if %mode%==1 set "finish=--captain-original"
if %mode%==2 set "finish=--captain-clean"
echo Left/Right changes lighting. Esc returns here.
"%GODOT%" --path . --windowed --resolution 1600x900 res://tools/review/captain_light.tscn -- %finish%
goto materials

:relics
echo A-E   Salt Court    F-J   Glassmere    K-O   Cairnmoor
echo               Sword   Axe   Hammer   Polearm   Staff
echo Salt Court      A      B      C        D        E
echo Glassmere       F      G      H        I        J
echo Cairnmoor       K      L      M        N        O
echo Pirate   1 Locksplitter    2 Briar Corsair     3 Ashen Mutiny
echo Seer     4 Scales of Oran  5 Gloaming Bough    6 Widow Lantern
echo Wispmire The Last Light - 7 Stormcaller  8 Seer
echo Knight   R Marrow Reaper   S Ember Sentence  T Sunshard  U Tidewing  V Twin Regents
echo Pirate   W Jade Wake       X Blood Wake      Both include Ghost Pistol
choice /c ABCDEFGHIJKLMNOPQ12345678RSTUVWX /n /m "Choose weapon, P gallery, Q back "
set "id=%errorlevel%"
if %id% EQU 17 goto choose
if %id% GTR 32 goto choose
if %id% EQU 0 exit /b
if %id% EQU 16 (
 "%GODOT%" --path . --windowed --resolution 1600x900 res://tests/empty_room.tscn -- --autotest=legend_gallery
 goto relics
)
set "hero=barrow_knight"
for %%i in (5 10 15) do if %id%==%%i set "hero=stormcaller"
if %id% GEQ 18 set "hero=wreck_captain"
if %id% GEQ 21 set "hero=ogham_seer"
if %id% EQU 24 set "hero=stormcaller"
if %id% GEQ 26 set "hero=barrow_knight"
if %id% GEQ 31 set "hero=wreck_captain"
if %id% GEQ 25 set /a id-=1
if %id% GEQ 18 set /a id-=2
choice /c YSQ /n /m "Y Training Yard, S Ring Street, Q back "
if errorlevel 3 goto relics
if errorlevel 2 (
 "%GODOT%" --path . res://prototypes/street_watch/watch.tscn -- --autotest=street_watch --explore-watch --first-person --armory --knight-contact --wide-cuts --cast-gestures --impact-nod --class=%hero% --relic=%id%
 goto relics
)
"%GODOT%" --path . res://scenes/training_yard.tscn -- --autotest=action --practice --first-person --armory --knight-contact --wide-cuts --cast-gestures --impact-nod --class=%hero% --relic=%id%
if errorlevel 1 pause
goto relics
