# Ring Street specialists

2027-01-02 • chatgpt/street-specialists on chatgpt/storm-heavy at aa3635f39599ea0dbb149c5027546265a95821cd, clean checkout. [Spec and commands](../../../specs/gearing/street-specialists.md).

Option 4 adds the Ebbwalker Harpooner, Rotbelly and Bellringer to the original twelve. The existing enemy rig carries a swelling belly or a brass bell. The hook uses the existing pull rules. No changes to weapon damage, shielding, base encounters or debuff presentation. The scripted player prioritizes targets by distance and angle and has no specialist-specific counters. Keep recordings private.

Review manual sidesteps, interrupts and target selection with this density. Art uses prototype attachments and existing game sounds. No Windows, multiplayer or full suite signoff.

Godot 4.8 Linux • `bash tests/check.sh unit gear-crowd gear-heavy street-specialists` passed including 2,507 unit checks. Verified the hook lane and sidestep, interrupted toll, two-wave limit, reinforcement scaling and pack completion, and early Rotbelly kill. In headless 15 fps replays all three players were hooked, a pool formed and one bell wave spawned. The wand cleared while both melee players died.

## Priority run • 2027-01-02 • REVIEW

The owner requested publication and the same three weapons prioritizing specialists. Append `--focus-specialists` for the second input policy. It uses normal aiming, a lateral dodge and Thunderclap. Melee backs off a swelling Rotbelly, and a hammer user can still swing into a blocking front rank. No extra stats or forced statuses. Compare outcomes as whole runs, not a weapon ranking. See the draft for latest results. Source for the trial is original Godot code using existing Wyrdmark assets.

For a second blades replay, append --cut-through alongside --focus-specialists. When the specialist is over four metres away, strike nearby bodies in the forward half of the view first. The initial focused run was trapped after Rotbelly. The follow-up cleared the same pack in 9.73 seconds after Drench in a 15 Hz headless rehearsal. This changes only the test input driver.
