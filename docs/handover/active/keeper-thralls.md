# LK15 • REVIEW • Drowned Thralls

Gabe approved the [swarm](../../../specs/lockkeeper/thralls.md) for B and asked for first-person video of survivors being washed away as Senan kneels. chatgpt/keeper-thralls stacks on #133 at b3e32ed846f6f4344a3723db83ed5cc36b1ec1aa, including #132. Target chatgpt/sandbox at 1c2083bebc03d0c4baf706276055453835cd12a4. No merge. #136 independently touches the gallery rig and boss for guest key playback. Reconcile those when approved. No shared hooks, RPCs or camera changes here.

Godot 4.8. Use fresh XDG_DATA_HOME. The recording workflow overlays only trial files on FP1 1e8e6245a8a052f4936ca94459e581a0206f4c69. Run on that overlay with the following flags. Omit --first-person on this branch. Add --packed-preview for the solo density test, which overrides only the count to six for one test. For human play use --autotest=lockkeeper --practice instead of the test and counter flags.

    godot --headless --fixed-fps 15 res://scenes/salt_court_trial.tscn -- --room=senan --first-person --lockkeeper --channel-keeper --class=wreck_captain --autotest=thralls --counter-melee

Before push the staged six-body run passed after fixing the test to count whole groups and giving Thralls collision against each other. The first run had clipping and mistakenly checked the second individual as the second group. No earlier verified commit for LK15. See verified results below.

## Results on 14d0267f9f718ca820863ab16428b39b94a24e92

[Draft #137](https://github.com/GabeSiggy/Wyrdmark/pull/137) • [FP1 capture and clock logs](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52605590163). Counterplay is the same in either camera. A fixed test seed and shortened initial wait place the first pack in view. Normal play retains Senan's existing timers. Thralls have contact separation from each other, with a collision exception for Senan. Rise and warning visuals use the existing water effects. Guest spawns use standard network presentation. A reliable undertow tell carries the add ID, destination and duration before the standard despawn. Only a detached model travels. No second combat target or reward is created. A root already applied before reversal retains its original timer.

Normal third-person branch, Godot 4.8. For each test run with an isolated data folder.

    godot --headless --fixed-fps 60 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --channel-keeper --class=wreck_captain --autotest=thralls_edges

Passed with thralls_edges, thralls, channel_keeper and keeper_kneel. The edge test checks an occupied spawn, missed pull, living cap, a killed Thrall, a surviving Strangler, an unrelated enemy and reset during travel. Some individual headless runs have ObjectDB and resource warnings on shutdown.

For the scripted local ENet probe, copy tests/autotest_kneel_party.gd and tests/autotest_thralls_party.gd to the same FP1 overlay as in the workflow. Start the host then one guest with a different name and --join=127.0.0.1 in place of --host. Add --five to all commands for four guests. Use a fresh XDG_DATA_HOME per process.

    godot --headless -- --port=25912 --first-person --lockkeeper --channel-keeper --room=senan --autotest=thralls_party --name=Host --class=wreck_captain --host

The initial two-player setup did not fix the boss near a target on the wet bank before the timed pull. Two adds spawned and there was no reversal. Disconnect during that failed probe also logged freed scene references. The revised test stages the host on the wet bank near Senan and moves them to the wheel at cast start while a guest holds the plate. No game changes. One pair and two five-player runs passed. All peers counted the full pack, then three or six moving models respectively and zero enemies left. All players hit during full kneel in each run. Five-player last contacts had 1.90 and 1.89 s left. No mixed classes or real Steam. The test uses ordinary travel input from the staged positions after the reversal.

Full local JOBS=5 LOGS=/tmp/swchecks bash tests/check.sh passed 125/125 entries, including 2,474 unit checks, lockkeeper, lockkeeper-live, lockkeeper-reverse, salt-senan, salt-senan-three and both Salt Court co-op halves. The two new standalone probes above ran separately on the same gameplay. The follow-up adds only these tests, UIDs and this checkpoint. For full CI on that newer commit see the PR.

Both published FP1 runs passed in Forward+ with software Vulkan, 1600×900, half-resolution 3D, 70° vertical FOV, 15 fps normal playback, seed 91027. The solo Wreck Captain strafes from the west plate, reaches the wheel, sends two or six bodies to the grate at about 7.85 s, then hits Senan with Press Gang from 4.86 m with 1.4 s left. This does not measure hardware performance or player reaction times.

Next review at eye height with mixed classes. In the six-body preview the close nameplates overlap, the Soaked tint hides much of the surface detail and the anchor partially covers Senan. Ask the HUD, material and viewmodel owners to review before increasing density. Inspect the bright round wake particles against dark water. No additional HUD event requested. Keep the existing guest key fix in #136 during integration. No merge, capture package, save or main changes.
