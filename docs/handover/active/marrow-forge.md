# Marrow Reaper • approval review

Status REVIEW. Branch chatgpt/marrow-forge stacked on chatgpt/marrow-reaper at dffba4c2543c124e28b590a0a98e9bbc8f29ddea (#193). Separate draft. Owner approved the grey silhouette and asked for the edge to lead. Owner approved proceeding to the sword studies in #197. No merge permission.

[Rebuild notes](../../../assets/models/marrow/SOURCES.md). 72,000 triangles from a million-triangle relief pass. Replaced the procedural slab for ID 22, preserving gameplay reach and timing. The tip, ember and motion of loose leather are cosmetic. Blender source and 4K maps can be regenerated. No third-party assets. The earlier untracked Godot sidecars in this checkout are excluded.

[First dungeon pass](../../../specs/first-person-view/reaper/before.jpg) • [Current first person](../../../specs/first-person-view/reaper/eye.jpg) • [Front](../../../specs/first-person-view/reaper/front.jpg) • [Side](../../../specs/first-person-view/reaper/side.jpg) • [Skull](../../../specs/first-person-view/reaper/skull.jpg) • [Blade](../../../specs/first-person-view/reaper/blade.jpg)

Five changes from the first in-room pass. Roll the sharpened side left, right and down through the combo. Lower the grip to show the hook. Catch cool highlights on the bevel. Recess and dim the eye. Vary core heat and preserve its dark rim. Still compare the smoothness of the bone, collar engraving and bronze blade panel with the concept. First-person hands leave the screen at rest.

Before reduction, the local Godot 4.8 unit suite passed 2625 checks. Training Yard marrow-edge and marrow-hit passed. The latter logged objects and a resource in use on shutdown in one headless run. Check CI and manual party appearance before merge. No multiplayer claim. The separate four-spell trial lives at claude/project-thread-a43by3, not in this branch.

To record, run the Salt Court trial with --fixed-fps 30 and game arguments --autotest=marrow --class=barrow_knight --first-person --armory --wide-cuts --knight-contact --room=senan --lockkeeper --marrow-movie. For the target recording run the Training Yard instead with --marrow-hit replacing the room and lockkeeper options. Frames go in .godot/marrow and .godot/marrow/target. Videos and the comparison page stay local.

January 2 budget fix for #194, locally tested a8460cf. V45 failed at 356,705 total. The post-bake index reduction keeps the original UVs and tangent data. Godot 4.8 heroes-knight passed with zero failures at 344,495 of 350,000 triangles. Rechecked the first-person mount and size and inspected skull and blade captures. No new performance or multiplayer run. Full CI pending on the new head. The independent sword draft needs this updated base for V45.
