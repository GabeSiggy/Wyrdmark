# Models, round 1: the changes from your review

**Kind:** make. **Status:** answered. Review the three Wispmire submissions together before marking this done.

**What and why:** your own review, [all models](../feedback/all-models.md), listed what to change on the characters and weapons. This puts those points in order. Make the parts one at a time, one pull request each, so a finished part can go into the game while you work on the next.

**Who does what:** the owner plays with friends on the evening of December 26. So Claude makes the changes on what is in the game today, following your review. You review them afterwards and can redo any of them. Please leave these files alone until Claude's pull request is in `main`: `weapons.py`, `knight_body.py`, `idles.py`, `folk.py`, `npc_goban.py` and the models they build.

**Your part, in this order**

1. **The two Wispmire reworks:** Changeling and Thornknight.
2. **The Thrall's stake,** the first fix of that group.
3. **The other small fixes** on the Wispmire creatures.

**Must keep**

- File names, the names of materials, bones and movements, and where hands hold a weapon. The game finds them by name.
- The triangle limits: 350,000 for a class, 400,000 for an enemy.
- Everything your review calls "what works".

**Hand back:** the changed `.glb` files with their scripts in `tools/blender/`, before and after pictures from `tests/autotest_studio.gd` (the front, and the view from 8 metres with `--game`), and an updated design note where the look changed.
