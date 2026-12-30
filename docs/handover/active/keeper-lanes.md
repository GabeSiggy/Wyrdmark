# LK18 • REVIEW • East wheel and reuse review

Gabe asked us to reuse proven tools, update the other agent's assignment and continue the Version B Brute. [Shared work guide](reuse-tools.md) and [trial assumptions](../../../specs/lockkeeper/brute.md). Branch chatgpt/keeper-lanes starts at #140 326d147c8d4e28d13823cce51493cd402b8e32b4. Stack after #132, #133, #137, #139 and #140. Target chatgpt/sandbox 1c2083bebc03d0c4baf706276055453835cd12a4. Keep #136 guest playback. No merges or release changes.

## First failure

On the stock trial with no WalkMap, the east Brute from (4.8, 0.1, -2.5) pressed against the gallery near (6.564, 0, 1.709) instead of reaching (17, 0, 4.5). He failed the 900 tick limit for both static east goals. Reproduce in an isolated Godot 4.8 save folder.

    godot --headless --fixed-fps 60 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --channel-keeper --class=wreck_captain --autotest=brute_lanes

Add --keeper-nav for the existing dungeon WalkMap baked once in the trial on authority. Add --keeper-north as well for an east Brute emerging near the north end of the grate. Join with identical trial flags. No shared hooks. Original trial and channel defaults unchanged. The map can affect every enemy including Senan. In the east test he heads north with navigation and south without it. Never enable this globally based on the Brute result.

## Moving comparison

Switch to --autotest=brute_east. FP3 capture uses the workflow overlay pinned to #142 e8d8102a884f01b24d4d46924aef3c7288816e27 and --first-person. Seed 91027, Wreck Captain, 70 degrees, staged start, east half wet. Walk forward from tick 268 to the wheel, then look at the Brute. Each run begins from the same plate. The test measures clear center rays against world geometry. It cannot certify perception, weapon visibility or an answerable attack.

Local 60 Hz FP3 with both options showed a clear center from tick 239 through 366. At first observed health loss on 401 the center was out of frame. The log identified the Brute. Treat as a review blocker. The scripted camera turns after arrival. The run checks reversal and carrier clearance separately. It is possible to pass those while failing readability.

Next ask a human to call the first swing before contact and to try the wheel from a standing start. Check a blocked north spawn and crossing behind the gallery. Check the key from the plate before tuning any damage. No human, Steam or hardware frame-rate conclusion.

## Test record

Trial code 37e4927e80159c2f77602f5eecc52a5bdfb12b90. [Draft #143](https://github.com/GabeSiggy/Wyrdmark/pull/143) and [FP3 render job](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52657789968). Local overlay applies player-side scripts and data from #142 over LK18. Keep the additional tests on that overlay as well. All ticks below are at 60 Hz. The runs are scripted with staged positions. These are samples, not latency or human reaction measurements.

| Version B | West plate / wheel ticks | East plate / wheel ticks | Moving east closest | HP lost by reversal |
| --- | --- | --- | --- | --- |
| No flags | 231 / 256 | Both timed out | 10.79 m | 0 |
| --keeper-nav | 231 / 256 | 566 / 312 | 10.99 m | 0 |
| Also --keeper-north | 231 / 256 | 563 / 223 | 1.98 m | 453.75 |

Plate then wheel are separate consecutive static goals. The moving run uses the normal player controls. Proximity is horizontal center distance. The second east outlet can be occupied by Senan so count actual survivors. On the north run the log shows the Drowned Brute hitting twice. The first observation of damage was 34 ticks after the center left view. These readings do not indicate whether part of the model remained on screen. The wash samples carrier centers only, not full mesh clearance. No newly imported assets.

Also run --autotest=brute --focus, --autotest=brute --bypass and --autotest=brute_edges with both flags. All passed in FP3. The west Captain landed Press Gang with 1.53 seconds in reserve. For local ENet use the host and guest commands in [LK15](keeper-thralls.md) with both LK18 flags. Two and five players passed the west thralls_party checks including four and seven carriers and two and five confirmed melee hits. No Steam test.

### Additional test-only probes

- On the same FP3 overlay run --autotest=brute_east_party instead of thralls_party on exactly two peers. Position the guest on the plate. The host starts 1.4 m east and moves to the wheel. Both processes passed, saw the Brute and full kneel, recorded two carriers including one east of the gallery and detected no carrier center through the deck. The host alone had a WalkMap. This does not cover network loss or the whole visual model.
- On the solo overlay use --autotest=brute_east_focus with both options. Scripted aim tracks the Brute on the first unobstructed center sample. Fire after 18 ticks and steer with analog inputs toward the wheel from tick 268. Shots on 257, 348 and 439 killed the Brute. The Captain reached the wheel on 435 with one hit taken, lost 226.875 health and reversed on 544. The 15 fps movie clock also passed with different damage rolls. Adding --hold intentionally reproduces a failure. Waiting until tick 320 to move reached the wheel on 487 and missed reversal. This is one alternate start, not a deadline sweep.

## Movie and cost

The linked render passed on Forward+ software Vulkan at 1×, 15 captured frames per second, 1600×900 output and half-scale 3D. This is the east bypass with --keeper-nav --keeper-north. It is a scripted real FP3 camera, not the plate and pistol comparison from #140. At 6.8 seconds the helmet enters close on the left. Near 7.2 seconds only part of the model remains as the Captain faces the wheel. At 10 seconds the wash bends left around the end of the gallery. The deck hides the final trip to the grate and Senan’s knees. This view cannot verify the last portion visually.

For the render the Brute center cleared the frustum and world ray from tick 238 through 392, then left view eight ticks before first damage on 401. At 445 it returned. Two survivors washed at 545. The 15 fps headless repeat showed a different center interval (238 through 368). Even with the window size supplied the headless and rendered intervals differ. Use the movie for visual review. Do not infer an unavoidable attack from a center ray. Keep the north path out of default play until an early tell and a legal response are verified.

In a scratch FP3 overlay, place Time.get_ticks_usec() calls immediately before and after WalkMap.make in the deferred trial hook. Five fresh headless launches of brute_edges with both flags measured 17.764, 12.968, 12.849, 19.446 and 22.635 ms for that synchronous call. Median 17.764 ms once on room load. Concurrent checks can affect these samples. No steady-state or GPU cost estimate. No instrumentation in the shipping code.

JOBS=6 LOGS=/tmp/lanereg bash tests/check.sh passed all 125 local entries, including 2,474 unit assertions, lockkeeper, lockkeeper-reverse, lockkeeper-live, salt-senan, salt-senan-three and all 15 co-op modes. This default regression ran during LK18 development. The isolated opt-in probes above cover additional flags. Some headless shutdown logs reported leaked resources. Verify exact-head CI before any integration.
