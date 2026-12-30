# FP16 • REVIEW

Player owner. Gabe requested broad cuts across the aim plane with direct targeting reserved for thrusts. Branch chatgpt/weapon-follow-through from #159 d0ae38b62bd6ae5a3eb52d91c18f8922c1a1e3ce. [Spec](../../../specs/first-person-view/follow-through.md).

Open Weapon Lab.cmd and choose 1. --wide-cuts requires the existing solo Knight rehearsal. Remove that flag for the direct comparison. No new thrust, networking or multiplayer damage rules. Basic cuts swing through empty space and sample the angular interval once per physics tick. Damage is once per enemy per attack. Full per-target damage is a provisional balance choice. Uses body volumes and line of sight, so the physical mesh and hit timing can still differ. Other first-person rigs use lower carry and quiet breathing. No exported build change.

Godot 4.8 on Windows. 18 targeted checks passed including eye-gait, sightline/cover in Knight contact, keeper-low, both wide cuts and all gesture checks. After adding two dummies, repeated bash tests/check.sh wide-hammer wide-sword. Both passed. Forward+ RTX 4070 60 Hz hammer capture recorded Right, Left, Left, Right with no reticle target on either. See local Knight-Wide02.mp4 at 13.6 s. Clip is silent. No Steam test.

The first sleeve extension scaled the parent bone and broke the grip. Replaced with a separate cloth mesh. Verify sleeve appearance on extreme cuts. Next compare blade and hammer face contact with the body approximation, measure melee crowd balance and confirm the feel before expanding beyond solo practice.
