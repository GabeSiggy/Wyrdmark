# First-person cover · REVIEW

Days 4–5, FP3 and AX1. Branch chatgpt/stormcaller-sightlines stacks on #141 at 1935964. Keep the 4e371bd multiplayer ZIP unchanged. No merge authorized.

The first-person reticle allowed a chest hit through a 1.54 m parapet five metres away because the enemy's eye could see the player's head. Code bd40c5c checks the aimed height against world collision. This affects all first-person reticle candidates. Camera-independent host validation is still open.

Godot 4.8 on the disposable camera staging source with the #134 and #136 overlay. The normal Stormcaller Lightning Bolt damaged the dummy on level ground, through the exposed head and across a three metre elevation change in both directions. Full cover, a covered chest and a wall raised during the cast all prevented damage. All five first-person action class tests also passed. Run bash tests/check.sh storm-sight eye-action-knight eye-action-storm. Full CI pending.

Next check edge aiming against irregular bosses, real stairs and moving targets. Record a miss and a successful counter. Do not infer Steam behavior or approve combat timing from these local tests.
