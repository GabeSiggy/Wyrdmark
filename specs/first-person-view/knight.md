# FP2 • Barrow Knight practice

Requested next step after FP1. Keep a reversible way to judge attack timing with the existing class.

- FP2.1 [Guess] Give the default Knight a blue-steel sword with a recessed fuller, brass triple spiral, a covered grip, finger plates, overlapping cuff and articulated wrist. A cosmetic replacement and the Captain continue to use their own meshes. The equipment seen by other players stays unchanged.
- FP2.2 Use swing_a, swing_b and swing_c as descending cut, return cut and overhead finish. Drive windup, contact, follow-through and recovery from the existing swing clock. Move the weapon slightly in step on the ground. Do not move the eye or collision body. Preserve the 0.68 s attack interval.
- FP2.3 [Guess] Try contact at 36%, 39% and 50% of the interval, configured in data/tuning/basic_attacks.tres. Enable delayed damage only for solo first-person practice with the default weapon, test saves and --knight-contact. Check the same reticle target and reach again at contact. A tap completes the committed blow. Clearing input on focus loss or starting an ability cancels it. No replacement target or second damage application.
- FP2.4 Ordinary launches, third person and online sessions retain their existing hit rules. This experiment has no swept hit volumes, multi-target cleave, new blocking rules or damage changes.
- FP2.5 Validate with the isolated Yard dummy using movement and mouse input. Require an undamaged windup, one hit per beat, a committed tap, no damage after turning away and no stale hit after cancellation. Check the raised forearm at the overhead apex and restore camera clipping distance on return to third person.
