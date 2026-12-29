# LK13 • ACTIVE • Channel Keeper

Gabe chose Version B with environmental effects from C. [Spec](../../../specs/lockkeeper/channel.md). chatgpt/keeper-channel in a separate worktree from sandbox 1c2083bebc03d0c4baf706276055453835cd12a4. No merges. A remains the default. Standalone adaptation of #130's key path and #129's recording harness. No dependency on merging either. Only the capture workflow overlays trial scripts on FP1 at 1e8e6245a8a052f4936ca94459e581a0206f4c69. Other owners retain player, campaign, networking and releases.

Run from project root with Godot 4.8 and fresh XDG_DATA_HOME. Remove --channel-keeper for A. Add --first-person only in a checkout containing #128.

    godot res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --class=wreck_captain --channel-keeper

For a controlled comparison add --autotest=channel_keeper after the game arguments. Use --headless --fixed-fps 60 before the scene for test logic only. Seed 91027. Step along rail, take the slice, walk from the west plate to the wheel during Pull the Plug. Each take has a fixed opening position and scheduled cast. Natural player collision and wheel progress. No changed damage or timings. The visible waves mark the drain. No added damage.

First local pass before publication passed B lockkeeper and channel_keeper. Next run full checks and Forward+ comparisons, record exact SHA on draft. Keep guest pose failure from #129 open. No Steam test or performance claim. Test oblique walls and the far end of the gallery before approval. Do not ship.
