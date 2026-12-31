# LK13 • BLOCKED for party use • Channel Keeper

Gabe chose B with environmental effects from C. [Spec](../../../specs/lockkeeper/channel.md). chatgpt/keeper-channel from sandbox 1c2083bebc03d0c4baf706276055453835cd12a4. [Draft #132](https://github.com/GabeSiggy/Wyrdmark/pull/132). No merges. A remains the default. The comparison adapts the steep finish from #130 and capture workflow from #129. Neither PR has to merge first.

## Play either version

From this branch in Godot 4.8 use the following command. Remove --channel-keeper for A. Keep --autotest=lockkeeper --practice for the test save and live controls.

    godot res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --class=wreck_captain --autotest=lockkeeper --practice --channel-keeper

For the first-person build use a new disposable worktree. This PowerShell example assumes the topic branch is checked out and the pinned FP1 commit is available. It leaves the original checkout alone. Use a new directory and stop on a failed command. Press X to switch views.

    git worktree add --detach ../keeper-fp-review 1e8e6245a8a052f4936ca94459e581a0206f4c69
    git -C ../keeper-fp-review restore --source=chatgpt/keeper-channel --worktree -- scripts/bosses/salt_court/lockkeeper.gd scripts/models/lockkeeper/keeper.gd scripts/models/lockkeeper/channel_tide.gd tests/autotest_channel_keeper.gd tests/autotest_channel_positions.gd
    godot --headless --path ../keeper-fp-review --import
    godot --path ../keeper-fp-review res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --class=wreck_captain --autotest=lockkeeper --practice --first-person --channel-keeper

## Evidence

[Matched Forward+ takes](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52556355959) at 78d52c98bc8610a79c10b2764030309ac3d2c751. FP1 SHA above. Solo Wreck Captain 91027, 70 degrees vertical, 1600 by 900 at half 3D scale and 15 fps movie playback. Software Vulkan. Scheduled attacks and starting positions. Normal movement and collisions. No frame-rate claim. Step left at 8.2 m, take a slice at 10 m and walk from the west plate to the wheel. Only B clears the rail at this mark. Both reverse the drain. The current warns of the existing pull and causes no extra damage.

The outer walkway, north wall and landing interrupted attacks in that revision. Follow-up code tested in the disposable FP1 tree raises guard during approach, tightens the stance at the stairs and pulls the grip inward near the north wall. It leaves the recorded positions and damage rules alone. In both 60 Hz and movie-clock tests both attacks reached stationary players on nine marks. At the far corner the upper arm still scales to 1.37 times nominal. No human or interpolated corner approval. For automated tests replace --autotest=lockkeeper --practice with --autotest=channel_keeper or --autotest=channel_positions and put --headless --fixed-fps 60 before the scene. The positions test is for B only.

LK11 walker at 5139e11973477c8452b28368ef238e58617ecc84 confirmed last safe starts 114 left and 137 back at the entrance, 114 left near the rail. B reverse and natural attacks passed. See draft for final check status. Solo test data only. No real Steam test.

Next coordinate guest presentation with the owner of networking. Using the LK11 keeper_peers test on two local ENet processes the guest took 3564 damage twice without seeing the key progress. Host reached phase 1. See #129 for the existing event request. Check wall recovery, long reach and visibility past the anchor before promotion. No shared script, camera, save or package changes.

## Build direction

[Read the role and weapon test](../../../specs/lockkeeper/channel.md). For the solo Captain add --counter-shot or --counter-melee to --autotest=channel_keeper. These start directly at the plate and aim through the player camera in the FP1 test tree. Reversal at the west wheel gave Powder Run a hit 10.61 m away with 4.93 s left. A run toward the grate until inside 4.9 m gave Press Gang a hit with 2.25 s left. This is one scripted trial per path, with no optimization of melee reach. It does not compare sustained damage or prove group balance. Class changes belong to the other thread.

The filmed commit passed LOGS=/tmp/chchecks JOBS=5 bash tests/check.sh (125 groups, including 2474 unit checks and both cooperative Salt Court tests). These results predate the corner adjustment. Check the pull request for the last tested follow-up.
