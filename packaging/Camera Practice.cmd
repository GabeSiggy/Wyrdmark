@echo off
setlocal
cd /d "%~dp0"
echo Wyrdmark - solo camera practice
echo Start Wyrdmark.exe instead to play with friends.
echo Follow the prompts for 90 seconds. Use X and then Enter to replay.
echo Option 3 is a separate solo Knight experiment. Stay in first person for it.
choice /c 123 /m "1 First person  2 Third person  3 Knight contact timing"
if errorlevel 3 goto timing
if errorlevel 2 goto third
start "" "Wyrdmark.exe" -- --autotest=eye_route --drive --class=barrow_knight --first-person
exit /b
:third
start "" "Wyrdmark.exe" -- --autotest=eye_route --drive --class=barrow_knight
exit /b
:timing
start "" "Wyrdmark.exe" -- --autotest=eye_route --drive --class=barrow_knight --first-person --knight-contact
