# Gravekeeper's Due | 03

The director approved the Hollow King finish on [#200](https://github.com/GabeSiggy/Wyrdmark/pull/200). No merge permission. This separate grey study on chatgpt/gravekeepers-due at 4527a957cf25f045e40221802e5c3775dc245ef5 uses chatgpt/hollow-king ef19592 as its base. [Draft lookup](https://github.com/GabeSiggy/Wyrdmark/pulls?q=head%3Achatgpt%2Fgravekeepers-due).

![Original Blender profile](../../../specs/first-person-view/gravekeepers-due/profile.jpg)
![Eye](../../../specs/first-person-view/gravekeepers-due/gravekeepers_due-eye.jpg)
![Inspection](../../../specs/first-person-view/gravekeepers-due/gravekeepers_due-poses.jpg)

Original procedural mesh based on the selected Wyrdmark concept. No third-party assets. The first cut had a seam at the hook, regular ribs, overlapping fingers, a hidden toe and the edge on the wrong side in the player view. Joined the bevel to the toe, varied the spine, spaced the lower fingers, opened the hook and rolled the eye mount. The toe still nearly meets the knuckles at rest.

With bpy 5.3 run python tools/blender/gravekeepers_due.py .godot/sword_shapes then both [Godot test commands](../../../specs/first-person-view/sword-shapes/README.md) with --gravekeepers-due appended. Use an isolated test profile. Godot 4.8 passed both mounts, scale (1.966 m by .785 m), upright pose, swing and training damage event. The local Grave-clay/gravekeepers_due.mp4 joins both frame sequences at 30 fps. Generated blend and GLB remain local and reproducible. Existing unrelated engine sidecars excluded.

Test fixture only. Twin Regents supplies combat data and yard effects. No production bake, standalone equip, multiplayer, boss damage or performance test. Confirm the silhouette with the owner before sculpting knuckles, binding and worn forged surfaces. CI on draft.
