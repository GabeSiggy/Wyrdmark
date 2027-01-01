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
echo [ cycles staves. ] cycles armor sets. Swap between fights.
echo B opens your bag. Press V for a free cursor to mix individual pieces.
echo Eye of the Gale - build Static from chains and rapid Spark finishers.
echo Still Autumn - use Drench to bring back Tidal Surge.
echo Saint of Ash - follow three Sparks with a Bolt on the marked foe.
echo The Last Light - fight within 10m to heal and recover Tide Barrier.
"%ENGINE%" --path . res://prototypes/street_watch/watch.tscn -- --first-person --armory --cast-gestures --class=stormcaller --street-trial --storm-tempo --storm-gear --autotest=street_watch --explore-watch
