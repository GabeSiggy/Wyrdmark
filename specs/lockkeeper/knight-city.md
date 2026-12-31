# SC • Knight campaign recording

Run the existing Salt Court campaign as one first-person Barrow Knight from the shingle. Record the real campaign Senan. Leave the B gallery, routes, campaign, player and normal saves alone. This is a solo observation tool. It does not replace the co-op checks or prove party balance.

Use a disposable profile and Godot 4.8. From the project root after import, run the following in Bash. For the whole uncut movie remove --headless and add --write-movie /path/to/knight.avi before the scene. Use a drive with plenty of free space.

    XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 15 res://scenes/salt_court.tscn -- --autotest=city_knight --first-person --knight-contact --class=barrow_knight --start=shingle --tour-safe --tour-boost --tour-rescue

- Without the three tour flags, death ends the attempt. The driver steers forward using WalkMap, turns the player view, holds left click and uses the test Knight rotation with assisted target selection and ground placement. The level seed varies. Read START in the log.
- [Guess] For a solo inspection use --tour-safe for damage protection and --tour-boost for the existing 5x damage mode. These alter difficulty, cooldown exposure and time spent in each fight. Some mechanics may be skipped.
- [Guess] With --tour-rescue, record a stall before a fight after under half a metre of progress in four seconds with no target, or after 210 seconds of approach. Wait for the four-second shot and use the existing admin door once for that encounter. Count each DOOR line. The separate --doors diagnostic goes to every door. Neither mode counts as an unassisted walk.
- The optional Linux --tour-film switch expects /tmp/footage and --disable-render-loop. It saves short, silent intervals of the same session at 15 frames per second and normal playback speed. The other frames still simulate. Use the emitted recording for exact positions and times. The ticks count the driving loop and exclude loading and door waits.
- Require seven BOSS lines with killed true, no death or script errors and DONE seven. A timeout, incomplete footage or a door rescue must be disclosed. Keep footage out of Git.

## SC • Lower drain comparison

On the FP9 joint build run the solo recording with --lower-drain instead of --tour-rescue. Require the shingle start. Reject admin doors. Follow the layout's six existing drain landmarks. Use normal jump input when stalled on an approach outside combat. Both difficulty assists remain optional.

    XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 15 res://scenes/salt_court.tscn -- --autotest=city_knight --first-person --knight-contact --class=barrow_knight --start=shingle --tour-safe --tour-boost --lower-drain

Expect six VIA entries, seven defeated bosses, DONE seven and zero doors. Inspect JUMP lines. To capture the entire movie remove --headless and set --write-movie with an absolute output path. [Guess] These landmarks apply only to the current shingle campaign layout. Keep the original control and earlier door-assisted comparison available.

## SC • One encounter excerpt

The first software render reached the 100-minute limit after Morrigh. To review a later fight in isolation replace --lower-drain with --doors --chapter=oran, brannoc, nine, dahan or hrafnkel. Use one ID per session. The admin command sets the start for that boss. The driver ends after a four-second window following engagement. This path must never report a full clear. For the rendering flags see .github/workflows/knight-upper.yml. [Guess] Limit the chapter-only camera draw distance to 58 m and use 40 percent internal 3D resolution on software Vulkan. Leave player and gameplay camera code alone. Label edits as staged samples.
