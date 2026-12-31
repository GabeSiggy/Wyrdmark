# FD7 • The ossuary • review

Gabe wants several skeletons and bones for dressing the Sunken City. [Spec](../../../specs/forge-dressings/spec.md). Branch chatgpt/forge-remains builds on #161 at b07aa52 and reuses prototypes/street_life/remains.gd byte for byte from #162 at 23c7ba1. Target chatgpt/sandbox. Review the delta from #161. No merge or package changes.

The new ninth bay appears in fresh galleries. Existing gallery drafts retain their layout. Use Ground clutter and Wall hangings in either case. The shared palette supplies the wall category to the existing mount test so new wall art uses the existing picking and placement paths. No extra collision, lights, sounds or interaction. [Guess] The caged skull is static and the chimes are silent.

## Evidence

Godot 4.8 on Linux, disposable imported FP9 project with these Forge sources, clean profiles. Both commands passed.

    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=dressings --verify-dressings
    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=glassmere --verify-combat

The 90 props peaked at 2,988 triangles and three surfaces. The first chimes were too thin to pick ahead of the scaled wall bounds on either face. Added a physical mounting bracket to the mesh. Both faces now pass. Verified draft round trips and undo/redo, including both party class draft checks. Inspected a Blender contact sheet from exported Godot geometry. Remaining review includes hardware lighting, human placement and full branch CI.
