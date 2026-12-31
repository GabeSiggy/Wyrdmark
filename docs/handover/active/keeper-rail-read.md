# LK12 • BLOCKED • rail reach experiment

2026-12-29. Follow-up to [LK11](https://github.com/GabeSiggy/Wyrdmark/pull/129) on chatgpt/keeper-rail-read independently from sandbox 1c2083bebc03d0c4baf706276055453835cd12a4. Do not merge. [Spec](../../../specs/lockkeeper/rail-read.md). No other writer on this topic found. Player, net, campaign, packages and audio untouched.

First experimental checkpoint. Last verified gameplay was sandbox with LK11 tests at 5139e11973477c8452b28368ef238e58617ecc84. Baseline at x=8.2 z=-9 aborts at tick 126. This pass measures the rail gap at commitment, steepens the overhead descent, rocks weight forward and changes withdrawal. No damage, aim, timing, range, collider or slice rule changes.

Run with isolated XDG_DATA_HOME and Godot 4.8 from the project root.

    godot --headless --fixed-fps 60 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --class=wreck_captain --autotest=lockkeeper --rail-check
    JOBS=3 bash tests/check.sh lockkeeper lockkeeper-reverse lockkeeper-live salt-senan salt-senan-three

Local exploratory direct sampling cleared the key and arms on 21 axial slam paths, including return. The guard at x=-2 against x=8.01 exposes excessive upper arm stretch (1.58 times nominal at impact). No claim of visual pass. Next verify actual contact and response boundary using LK11, resolve stretch and check interpolated footage, oblique attacks and walls. Guest windup is still blocked on the replication owner per #129. No Steam, performance, player calls or promotion.
