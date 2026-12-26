# Models, round 1: the changes from your review

**Kind:** make. **Status:** open for the two last details. The three Wispmire submissions are in the game files. Claude's answer: [Wispmire](../feedback/wispmire.md).

**What and why:** your own review, [all models](../feedback/all-models.md), listed what to change on the characters and weapons. This puts those points in order. Make the parts one at a time, one pull request each, so a finished part can go into the game while you work on the next.

**Who does what:** Claude made the changes on what is in the game today (see [the review request](review-models-claude.md)). The Wispmire creatures are yours.

**Your part, in this order**

1. Done: the Wispmire creatures.
2. **The storm staff's cloud,** from [your own review](../feedback/models-claude.md): sink the last three puffs into the mass and end it in a wisp.
3. **The grave glaive:** open a thin strip of air along the ghost edge, so it can't be mistaken for the cleaver.

**Must keep**

- File names, the names of materials, bones and movements, and where hands hold a weapon. The game finds them by name.
- The triangle limits: 350,000 for a class, 400,000 for an enemy.
- Everything your review calls "what works".

**Hand back:** the changed `.glb` files with their scripts in `tools/blender/`, before and after pictures from `tests/autotest_studio.gd` (the front, and the view from 8 metres with `--game`), and an updated design note where the look changed.
