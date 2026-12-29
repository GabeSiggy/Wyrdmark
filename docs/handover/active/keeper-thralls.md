# LK15 • ACTIVE • Drowned Thralls

Gabe approved the [swarm](../../../specs/lockkeeper/thralls.md) for B and asked for first-person video of survivors being washed away as Senan kneels. chatgpt/keeper-thralls stacks on #133 at b3e32ed846f6f4344a3723db83ed5cc36b1ec1aa, including #132. Target chatgpt/sandbox at 1c2083bebc03d0c4baf706276055453835cd12a4. No merge. #136 independently touches the gallery rig and boss for guest key playback. Reconcile those when approved. No shared hooks, RPCs or camera changes here.

Godot 4.8. Use fresh XDG_DATA_HOME. The recording workflow overlays only trial files on FP1 1e8e6245a8a052f4936ca94459e581a0206f4c69. Run on that overlay with the following flags. Omit --first-person on this branch. Add --packed-preview for the solo density test, which overrides only the count to six for one test. For human play use --autotest=lockkeeper --practice instead of the test and counter flags.

    godot --headless --fixed-fps 15 res://scenes/salt_court_trial.tscn -- --room=senan --first-person --lockkeeper --channel-keeper --class=wreck_captain --autotest=thralls --counter-melee

Before push the staged six-body run passed after fixing the test to count whole groups and giving Thralls collision against each other. The first run had clipping and mistakenly checked the second individual as the second group. No earlier verified commit for LK15. Running JOBS=5 LOGS=/tmp/swchecks bash tests/check.sh. Next check the recording, cleanup, guests and test results. No Steam, human or hardware claims.
