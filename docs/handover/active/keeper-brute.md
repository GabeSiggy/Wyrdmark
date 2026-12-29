# LK17 • ACTIVE • Drowned Brute

Gabe asked for a distinctive priority enemy in B, first-person footage and a comparison with Darktide and open-source combat examples. [Spec and assumptions](../../../specs/lockkeeper/brute.md). Branch chatgpt/keeper-brute stacks on #139 at 32cb753b33b51ad8c9771bf42d5e375b985de245, including #132, #133 and #137. Draft to chatgpt/sandbox at 1c2083bebc03d0c4baf706276055453835cd12a4. Preserve #136 separately on integration. No merge. Shared camera, net, HUD, engine, campaign and A unchanged.

Reproduce with Godot 4.8 and a fresh XDG_DATA_HOME on the isolated FP1 overlay from .github/workflows/keeper-brute.yml (1e8e6245a8a052f4936ca94459e581a0206f4c69). Replace --focus with --bypass for the identical approach without pistol use. Replace the test flags with --autotest=lockkeeper --practice for manual play. Add --no-brute for LK16. Omit --first-person if using the branch without the FP1 overlay.

    godot --headless --fixed-fps 15 res://scenes/salt_court_trial.tscn -- --first-person --room=senan --lockkeeper --channel-keeper --class=wreck_captain --autotest=brute --focus

No verified commit yet. Both local movie-clock probes passed. The first scheduled trigger at tick 92 left the Brute alive after two hits. Starting at tick 70 fit a third real shot before travel. No changes to player timing. Six-body density probe tracked seven wakes and one name. Running JOBS=5 LOGS=/tmp/brchecks bash tests/check.sh. Next review actual renders, both party sizes and ward edge cases. No human or Steam results.
