# LK14 • ACTIVE • Senan goes to his knees

Version B only. [Spec](../../../specs/lockkeeper/kneel.md). chatgpt/keeper-kneel from be8db1c0d782c851ed74126bef7add51896585c4 on #132. Draft to sandbox per Gabe. This includes #132, so review LK14 as the delta from that SHA. No merge. A and campaign unchanged. No dependency on modifying player or network code.

Use Godot 4.8 and a fresh XDG_DATA_HOME. With a copy of the FP1 tree pinned in the capture workflow, copy the indicated trial files and add --first-person after the separator. For interactive practice replace the test and counter arguments with --autotest=lockkeeper --practice. For the pistol run use --counter-shot instead of --counter-melee.

    godot --headless --fixed-fps 60 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --channel-keeper --class=wreck_captain --autotest=keeper_kneel --counter-melee

The original dragged tell now articulates thighs, knees, calves and boots in B. Senan plants his key with both hands and rises within the existing five seconds. No damage, movement, player, camera, spawn or timing changes. LK13 wheel walk reused. First local 15 fps movie-clock probe reached both knee centers at 0.56 m, lowest outer tooth at 0.03 m and Press Gang with 2.2 s left. Check the PR for results on the published SHA. Next verify FP1 footage, guest presentation and checks. Guest gallery strike issue from #129 remains independent. No human, Steam or hardware performance results.
