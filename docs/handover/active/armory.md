# FP10 • REVIEW • 2026-12-30

Gabe requested weapon studies after class gloves, including a Captain rapier and offhand pistol. Player branch chatgpt/first-person-armory includes #149 and #151 on #148. [Spec](../../../specs/first-person-view/armory.md).

Run the training yard with --first-person --armory and --class=wreck_captain, barrow_knight or stormcaller. Drop --armory to compare. These original visual models change local presentation only. World and party still see the original weapon. No item grants, projectile, collision or timing changes. Powder Run triggers recoil. Weigh Anchor still reels enemies.

Godot 4.8 Windows Forward+ RTX 4070, 1280×720, 75 degree FOV at capture. Three rendered eye_view runs passed. The crystals looked flat so the second pass uses shaded facets. Passed bash tests/check.sh armory-knight armory-storm armory-captain knight-contact storm-cast storm-sight keeper-low action-captain.

Human weight, fingertip fit, multiplayer and GPU frame cost still need review. Inspect the pistol index finger and cuff during recoil. The staff maps its glow to one existing focus material. Keep the three world filaments intact.
