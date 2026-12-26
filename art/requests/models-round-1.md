# Models, round 1: the changes from your review

**Kind:** make. **Status:** open

**What and why:** your own review, [all models](../feedback/all-models.md), listed what to change on the characters and weapons. This puts those points in order. Make the parts one at a time, one pull request each, so a finished part can go into the game while you work on the next.

**Order**

1. **The three reworks:** Changeling, Storm staff, Thornknight. The Storm staff first, because players hold it today. The other two aren't in any fight yet.
2. **The first fix of each group:** the Knight's helm ridges, the roll of the three Knight blades in the resting grip, the Bell-Warden's lower lip, the Thrall's stake, Goban's hammer.
3. **The other small fixes** from the review, group by group. Classes and Saltgrave before Wispmire, because those are in the game.

**Must keep**

- File names, the names of materials, bones and movements, and where hands hold a weapon. The game finds them by name.
- The triangle limits: 350,000 for a class, 400,000 for an enemy.
- Everything your review calls "what works".

**Hand back:** the changed `.glb` files with their scripts in `tools/blender/`, before and after pictures from `tests/autotest_studio.gd` (the front, and the view from 8 metres with `--game`), and an updated design note where the look changed.
