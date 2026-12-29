# LK16 • ACTIVE • Wet surfaces, undertow and focused Thrall plates

Gabe asked for the [three presentation changes](../../../specs/lockkeeper/wake.md) and matching FP1 footage. Branch chatgpt/keeper-wake on #137 at 96193840b44d08a3d9e4128a1dd103850d8f2bfd, including #132 and #133. Target chatgpt/sandbox at 1c2083bebc03d0c4baf706276055453835cd12a4. Preserve #136 guest playback during integration. No merge. No edits to shared HUD, shaders, FX, camera, player, network or campaign.

Run the following on this branch with fresh XDG_DATA_HOME. Add --packed-preview to preview a full party’s six bodies under solo rules. For FP1 overlay the files in .github/workflows/keeper-wake.yml on 1e8e6245a8a052f4936ca94459e581a0206f4c69 and add --first-person after the separator. For interactive practice replace test and counter flags with --autotest=lockkeeper --practice.

    godot --headless --fixed-fps 15 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --channel-keeper --class=wreck_captain --autotest=thralls_wake --counter-melee

Prepublication Godot 4.8 FP1 probes passed at both counts. Initially three labels flashed on spawn. The trial now hides names and bars on ready before selecting a visible focus each frame. Six-body test found one name, one bar, six toned-down skins and six wakes. No verified commit yet. Running JOBS=5 LOGS=/tmp/wchecks bash tests/check.sh. Next review both Forward+ clips and repeat network and reset probes. No human, Steam or hardware performance results.
