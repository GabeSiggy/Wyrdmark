# LK11 • ACTIVE • gallery eye-height baseline

2026-12-29. chatgpt/keeper-eye-read from verified sandbox 1c2083bebc03d0c4baf706276055453835cd12a4, after LK9. Separate worktree, unrelated local changes and distributed builds untouched. Draft pending checks. [Requirements](../../../specs/lockkeeper/eye-read.md). The other agent owns player systems, shared audio, networking, HUD, Forge and release. Do not merge.

First precommit reproduction on unchanged attack code. Aim at a stationary Captain (8.2,2.6,-9) from (0,0,-9). At tick 126 the slam aborts against (7.6,3.7,-9.088). No damage. The same target at x=10 takes damage on tick 132. Rail cancellation blocks approval. No motion changes. The trial has no high attack within 8.1 m. Use real floor cone at 3.1 and 8 m.

Run Godot 4.8 with isolated XDG_DATA_HOME, --headless --fixed-fps 60 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --class=wreck_captain --autotest=keeper_eye --view=third. Views level and pitch are eye-height proxies only. Pitch uses synthetic mouse deltas through the player's existing function. No gameplay camera. Cast schedule is controlled, AI selection paused. Reset Senan before each commitment. The timing script measures motion and sound requests, not human recognition or sound at the ear. Use the separate LK9-derived capture job for normal-speed Forward+ playback. Test clock and rendering speed are different.

Next establish the last legal walking starts, record matched clips, note missing views, validate live AI and the party path, then review before polishing. No claim of Steam or user testing.
