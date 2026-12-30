# Class gloves • REVIEW

2026-12-30 07:14 UTC. Branch `chatgpt/class-gloves` on #148 at d13f418135f02307588e1c0d33546e96223bb4a6. Code and art 5e682255a906d57c99bbfb54e920a6e5ac4174fd. New isolated checkout. Excluded unrelated generated UIDs. PR pending.

Gabe asked for distinct first-person hands with existing weapon behavior. [FG1–3 and visual assumptions](../../../specs/first-person-view/gloves.md). New articulated Seer, Captain and Binder replace the rigid shared fist. Knight and Stormcaller have new plate and stitching. Each uses the existing CC0 scans on original Blender geometry. Grip-space wrist and socket are unchanged. Leave the shared weapon solver, world rigs and timing intact when replacing weapons.

![First-person glove comparison](../visuals/glove-comparison.jpg)

Left is the previous glove. Right is this branch. Rows show Knight, Stormcaller, Seer, Captain and Binder. Crops are from real 1280×720 Forward+ yard launches at fixed 60 Hz. Use `--autotest=eye_view --class=ogham_seer --glove-photos` on training_yard.tscn and repeat with each class. Captures go in .godot. The shot is after switching to first person.

Godot 4.8 on Windows passed the five rendered launches and the following 16 checks.

    bash tests/check.sh eye-seer eye-captain eye-binder eye-view eye-start knight-contact storm-cast storm-sight eye-action-knight eye-action-storm keeper-counter eye-gait action-seer action-binder action-captain unit

Full suite, Steam, every wardrobe item and precise fingertip intersections remain unverified. Check close views of the Seer staff bindings and Captain haft when building the next weapons. No gameplay collision or combat clock was changed. Keep this branch for visual review and leave the party ZIP alone.
