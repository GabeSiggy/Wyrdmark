# LK14 • REVIEW • Senan goes to his knees

Version B only. [Spec](../../../specs/lockkeeper/kneel.md). chatgpt/keeper-kneel from be8db1c0d782c851ed74126bef7add51896585c4 on #132. Draft to sandbox per Gabe. This includes #132, so review LK14 as the delta from that SHA. No merge. A and campaign unchanged. No dependency on modifying player or network code.

Use Godot 4.8 and a fresh XDG_DATA_HOME. With a copy of the FP1 tree pinned in the capture workflow, copy the indicated trial files and add --first-person after the separator. For interactive practice replace the test and counter arguments with --autotest=lockkeeper --practice. For the pistol run use --counter-shot instead of --counter-melee.

    godot --headless --fixed-fps 60 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --channel-keeper --class=wreck_captain --autotest=keeper_kneel --counter-melee

The original dragged tell now articulates thighs, knees, calves and boots in B. Senan plants his key with both hands and rises within the existing five seconds. No damage, movement, player, camera, spawn or timing changes. LK13 wheel walk reused. First local 15 fps movie-clock probe reached both knee centers at 0.56 m, lowest outer tooth at 0.03 m and Press Gang with 2.2 s left.

## Owner review

[Draft #133](https://github.com/GabeSiggy/Wyrdmark/pull/133) • [FP1 recordings](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52561648957) • [Pressure proposal](../../../specs/lockkeeper/pressure-proposal.md)

Last verified gameplay commit 4ba547ad15c7612d2d77a9363c63508acebf949f. The recordings overlay the trial files onto #128 at 1e8e6245a8a052f4936ca94459e581a0206f4c69. See .github/workflows/keeper-kneel.yml for the file list and exact capture commands. The recording workflow runs on draft opening only. Rerun the linked job for the original two clips. No camera code ships here.

Both scripted solo captures passed at seed 91027, vertical FOV 70°, 1600×900, half-scale 3D, Forward+ software Vulkan, 15 frames per second at normal playback. Press Gang hit at 4.86 m with 2.20 s left. Powder Run hit at 10.61 m with 4.93 s left, during descent. The full kneel lasts about three of the five seconds. Check the anchor against Senan's upper body as he falls. It masks part of the silhouette. Ask the viewmodel owner to review before changing anything shared. The inherited guest gallery key attack issue in #129 remains open. These are scripted routes, not evidence of human readability, live Steam behavior or hardware performance. Some solo headless runs reported ObjectDB and resource cleanup warnings on quit.

## Local network reproduction

Use the same isolated FP1 overlay, also copying tests/autotest_kneel_party.gd. Give each process its own empty XDG_DATA_HOME and run the host first.

    godot --headless -- --port=24882 --first-person --five --lockkeeper --channel-keeper --room=senan --autotest=kneel_party --name=Host --class=wreck_captain --host

For four guests replace --host with --join=127.0.0.1 and use unique names Guest1 through Guest4. For two players omit --five everywhere and use one guest. Positions for the west plate, wheel and nearby allies are staged. The run in uses movement input. Hits count once per distinct source at the host during the fully lowered pose. Require all processes to return to guard and exit zero.

The first five-person schedule produced five damaging contacts but one came before full descent. Only four counted. Adjusted the test to swing after the pose settles and at least 1.4 s has elapsed. No gameplay timing change. The next run counted five, with 3.60 to 1.95 s remaining. Simultaneous guest disconnects produced six ENet send errors after combat. The test now staggers departures.

The final two- and five-player ENet probes each passed once with staggered exits and no logged errors. Two and five different Captains respectively connected while fully down. In the last five-player run the hits spanned 3.59 to 1.98 s remaining. No claims for other melee ranges or live latency. If simultaneous disconnects recur in normal play, report the roster broadcast at scripts/net/net.gd line 374 to the network owner. No shared fixes here.

Next have a mixed party try the opening before deciding on the proposal. Check short weapons from the far side and whether the west wheel player can see Senan through their weapon. Keep the original version available.

Local Godot 4.8 regression run at the gameplay SHA above passed all 125 entries with JOBS=5 LOGS=/tmp/kchecks bash tests/check.sh. This includes 2,474 unit assertions, lockkeeper, lockkeeper-reverse, lockkeeper-live, salt-senan, salt-senan-three and both full Salt Court co-op halves. The added party probe ran separately against that gameplay with the pinned FP1 overlay. The follow-up checkpoint adds the probe, test UIDs, notes and recording trigger change. No runtime changes. Full suite status for the checkpoint itself is tracked on the PR.
