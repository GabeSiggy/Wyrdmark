# LK18 • ACTIVE • East wheel and reuse review

Gabe asked us to reuse proven tools, update the other agent's assignment and continue the Version B Brute. [Shared work guide](reuse-tools.md) and [trial assumptions](../../../specs/lockkeeper/brute.md). Branch chatgpt/keeper-lanes starts at #140 326d147c8d4e28d13823cce51493cd402b8e32b4. Stack after #132, #133, #137, #139 and #140. Target chatgpt/sandbox 1c2083bebc03d0c4baf706276055453835cd12a4. Keep #136 guest playback. No merges or release changes.

## First failure

On the stock trial with no WalkMap, the east Brute from (4.8, 0.1, -2.5) pressed against the gallery near (6.564, 0, 1.709) instead of reaching (17, 0, 4.5). He failed the 900 tick limit for both static east goals. Reproduce in an isolated Godot 4.8 save folder.

    godot --headless --fixed-fps 60 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --channel-keeper --class=wreck_captain --autotest=brute_lanes

Add --keeper-nav for the existing dungeon WalkMap baked once in the trial on authority. Add --keeper-north as well for an east Brute emerging near the north end of the grate. Join with identical trial flags. No shared hooks. Original trial and channel defaults unchanged. The map can affect every enemy including Senan. In the east test he heads north with navigation and south without it. Never enable this globally based on the Brute result.

## Moving comparison

Switch to --autotest=brute_east. FP3 capture uses the workflow overlay pinned to #142 e8d8102a884f01b24d4d46924aef3c7288816e27 and --first-person. Seed 91027, Wreck Captain, 70 degrees, staged start, east half wet. Walk forward from tick 268 to the wheel, then look at the Brute. Each run begins from the same plate. The test measures clear center rays against world geometry. It cannot certify perception, weapon visibility or an answerable attack.

Local 60 Hz FP3 with both options showed a clear center from tick 239 through 366. At first observed health loss on 401 the center was out of frame. The log identified the Brute. Treat as a review blocker. The scripted camera turns after arrival. The run checks reversal and carrier clearance separately. It is possible to pass those while failing readability.

Next review the Forward+ movie and human response. Compare a party, a blocked outlet and the crossing behind the gallery. Check the key from the plate before tuning any damage. No human, Steam or hardware frame-rate conclusion.
