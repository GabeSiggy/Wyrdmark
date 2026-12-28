@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if exist "%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
if not exist "%ENGINE%" set "ENGINE=godot.exe"
"%ENGINE%" --version | findstr /B /L "4.8.stable" >nul
if errorlevel 1 (
 echo Install Godot 4.8 stable or add its executable to PATH as godot.exe.
 pause
 exit /b 1
)
if not exist override.cfg copy /-Y captain-profile.example override.cfg >nul
fc /b override.cfg captain-profile.example >nul
if errorlevel 1 (
 echo Please use a separate Captain checkout. Existing override.cfg left untouched.
 pause
 exit /b 1
)
echo First import can take several minutes.
"%ENGINE%" --headless --path . --import
if errorlevel 1 goto failed
echo 1. Free play in Training Yard
echo 2. Watch the Captain demonstration
echo 3. Record the demonstration to your Videos folder
echo 4. Play the full game with an isolated save profile
echo 5. Grief Binder free play in Training Yard
choice /c 12345 /n
if errorlevel 5 goto binder
if errorlevel 4 goto game
if errorlevel 3 goto movie
if errorlevel 2 goto demo
"%ENGINE%" --path . res://scenes/training_yard.tscn -- --autotest=action --class=wreck_captain --practice
goto end
:movie
if not exist "%USERPROFILE%\Videos" mkdir "%USERPROFILE%\Videos"
set "OUT=%USERPROFILE%\Videos\Wreck-Captain-%RANDOM%-%RANDOM%.avi"
"%ENGINE%" --path . --windowed --resolution 1280x720 --write-movie "%OUT%" --fixed-fps 30 res://scenes/training_yard.tscn -- --autotest=captain --class=wreck_captain --film
if errorlevel 1 goto failed
echo Saved "%OUT%"
pause
exit /b 0
:demo
"%ENGINE%" --path . res://scenes/training_yard.tscn -- --autotest=captain --class=wreck_captain --film
goto end
:binder
"%ENGINE%" --path . res://scenes/training_yard.tscn -- --autotest=action --class=grief_binder --practice
goto end
:game
"%ENGINE%" --path .
:end
if not errorlevel 1 exit /b 0
:failed
echo Godot reported an error. Please check the console.
pause
exit /b 1
