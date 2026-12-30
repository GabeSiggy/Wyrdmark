# Knight melee • REVIEW
Updated 2026-12-30 04:04 UTC. Gabe requested Knight melee after FP7. See specs/first-person-view/melee.md FP8.1–3. Branch chatgpt/knight-melee stacks on chatgpt/grip-cast #144 at 5816b5d. Tested code 867b5094dad608cbf0becfdacd110594284363b6. Four unrelated generated UIDs present locally were excluded.

The diagonal, returning and overhead cuts now expose more blade at contact and bank with the existing sway setting. No gameplay timing changes. Preserve the party ZIP. Delayed hit checks still require the FP2 solo practice flags.

## Evidence
Godot 4.8 Forward+ at 1280×720, fixed 60 Hz, first person, yard, seed 82041 at test start. Same input at baseline 5816b5d with trace instrumentation and revised build. Local Director Review files FP8-compare.mp4 (new right), FP8-Knight.mp4 and FP8-edges.mp4 are optional silent 30 fps captures. On the Lone Dummy the 60 Hz damage frames 219, 261 and 307 stayed fixed. Projected blade spans at damage rose from 121/88/60 to 290/255/249 pixels. Maximum revised centerline error below 0.01 pixels in the stationary filmed chain. Cuff clearance estimated by envelope, not mesh intersection.

Both the near miss and cover raised after commitment suppressed damage. Cover sampled frame 766 from (-22,1.6501,-7.4417) along (0,-0.1346,-0.9909), first obstruction (-22,1.4996,-8.55). One downhill hit at frame 828. No local failure. Synthetic yard geometry only.

Run bash tests/check.sh eye-view eye-start action-knight eye-gait eye-route-third knight-contact eye-route-first eye-action-knight eye-action-storm storm-sight storm-cast. All passed. For the revised clip create sibling fp8-after, then launch training_yard.tscn at fixed 60 fps with -- --autotest=knight_contact --class=barrow_knight --first-person --knight-contact --blade-film --melee-after.

## Remaining
Review normal-speed weight. Coordination note on #144 requests a separate contact investigation. Third-person action and Lightning Bolt regression checks passed, but no paired host/guest tick traces, physical swept sword volume, moving boss test or backend comparison here. CI pending. No merge authorized.
