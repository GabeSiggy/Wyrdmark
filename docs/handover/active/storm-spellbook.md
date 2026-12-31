# Stormcaller spellbook preview

Branch chatgpt/storm-spellbook builds on 11b7478 (#173). Try Weapon Lab
option 7. Player-facing timing and combat data are unchanged. The palm
uses the existing arm rig and shared ribbon mesh. The local first-person
view substitutes thinner palm rays and short hand effects for selected
world beams and large self bursts. Existing peer messages are preserved.
Ball Lightning has a new visual in both cameras. Its visual child interpolates
to the moving game object over 0.30 s. Zone and zap logic stay on the parent.

For the labeled reel, launch scenes/training_yard.tscn with engine options
--fixed-fps 60 --resolution 1280x720 and user arguments --autotest=storm_cast
--first-person --class=stormcaller --armory --cast-gestures --spellbook
--blade-film. Encode .godot/staff-film/%04d.jpg at 30 fps. Use the BOOK
frame count divided by two to exclude leftover frames. Without --spellbook,
the same test records cancellation, Lightning Bolt, held Spark and Drench.

The spellbook test stages each active spell in slot zero in memory, refills
resources, resets cooldowns, supplies three Sparks for spenders and moves
the player for melee. This is a showcase. The HUD, pacing and overlapping
zones do not represent a legal simultaneous loadout. The test uses actual
try_use and checks the release signal, hand visibility, return to rest and
rendered effects. Confirm moving targets, multiplayer replication, alternate
spender combinations and exports separately.
