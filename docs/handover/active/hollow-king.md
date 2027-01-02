# Hollow King | material review

Original axe study on chatgpt/hollow-king at 1d55c0f10025d411f7b3c1d219bcc1e7f29133f4, based on chatgpt/ember-sunshard ce8b1faa45ac72fd57c34b3fa4bedf7632085797 (#197). [Draft #200](https://github.com/GabeSiggy/Wyrdmark/pull/200). Existing unrelated local engine sidecars excluded. No merge permission.

The director shortlisted 01 Hollow King, 03 Gravekeeper's Due, 05 The Unburied, 06 Tidewing, 07 Jade Wake and 08 The Last Benediction. Starting with 01 is a proposed order. No other shortlist asset changed.

![Profile](../../../specs/first-person-view/hollow-king/profile.jpg)
![First person](../../../specs/first-person-view/hollow-king/hollow_king-eye.jpg)
![Poses](../../../specs/first-person-view/hollow-king/hollow_king-poses.jpg)

## After shape approval

![Senan from the player's eyes](../../../specs/first-person-view/hollow-king/hollow_king-finished-eye.jpg)
![Front, side and details](../../../specs/first-person-view/hollow-king/hollow_king-finished-poses.jpg)

Five differences from the goal and revisions since clay

1. The first grip hid the eye sockets. Raised the head and moved the grip lower and farther from the camera. [First pass above, revised below](../../../specs/first-person-view/hollow-king/grip-review.jpg).
2. Light filled the entire orbit. Reduced intensity toward the bone and kept a deep shadow around each eye.
3. The open mouth read as a hole. Recessed the source and added curling blue fire below the teeth.
4. The crescents lacked relief. Fitted raised gold wire to curved steel and varied polish and oxidation.
5. The donor weapon had a warm hit. A cold trail now follows the cutting edge and paired wisps peel away on contact.

[Source, export warning and reproduction](../../../assets/models/hollow_king/SOURCES.md). Follow the two [Godot test commands](../../../specs/first-person-view/sword-shapes/README.md) with --hollow-king appended. Use an isolated profile. Add --clay for the original study after generating it. Without the fixture, launch with -- --hollow-king and equip Twin Regents as the Knight. Local visual substitution only, no standalone unlock, damage or network change.

Godot 4.8 Forward+ at 1600×900. Passed both mounts, 38,605 triangles on one weapon surface, independent materials, upright stance, soul effect, trail colour, target contact, flash and cooldown. Unit suite 2625/2625 passed. Full CI tracked on #200. No multiplayer, boss damage or frame time benchmark. The local King-finish/hollow_king.mp4 is four seconds in the hall then four in the yard. Regenerate at 30 fps from .godot/sword_finish/hollow_king and its target folder. Masters and video stay local.

Next review the first-person carry and socket brightness with the director before moving to 03. No merge without approval.
