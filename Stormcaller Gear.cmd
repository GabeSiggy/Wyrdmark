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
echo Stormcaller - Ring Street gear trial
echo [ cycles weapons. ] cycles armor sets. Swap between fights.
echo B opens your bag. Press V for a free cursor to mix individual pieces.
echo Eye of the Gale - build Static from chains and rapid Spark finishers.
echo Still Autumn - use Drench to bring back Tidal Surge.
echo Saint of Ash - follow three Sparks with a Bolt on the marked foe.
echo The Last Light - fight within 10m to heal and recover Tide Barrier.
echo The Tidemark Codex - three charges (two per centered shot from 12m) make Lightning Bolt free, instant and doubled.
echo Thunderwake - soak enemies then hold left click for two-handed slams that stagger common foes.
echo Forked Skies - four quick cuts heal you. Press 3 for empowered Static Arc.
echo.
echo 1. Wand and spellbook    2. Stormhammer    3. Twin blades    4. Original staves
choice /C 1234 /N /M "Starting weapon: "
set "pick=%errorlevel%"
set "family="
if %pick% EQU 1 set "family=--equip=wand"
if %pick% EQU 2 set "family=--equip=hammer"
if %pick% EQU 3 set "family=--equip=blades"
choice /C 1234 /N /M "Ring Street encounter: 1. Pair   2. Ten   3. With heavies   4. Heavies and specialists "
set "pack="
if errorlevel 2 set "pack=--storm-crowd"
if errorlevel 3 set "pack=--storm-crowd --storm-heavies"
if errorlevel 4 set "pack=--storm-crowd --storm-heavies --street-specialists"
"%ENGINE%" --path . res://prototypes/street_watch/watch.tscn -- --first-person --armory --cast-gestures --class=stormcaller --street-trial --storm-tempo --storm-gear --autotest=street_watch --explore-watch %family% %pack%
