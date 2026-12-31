# Forge dressings • ACTIVE

2026-12-30. Branch chatgpt/forge-dressings from chatgpt/sandbox 1c2083bebc03d0c4baf706276055453835cd12a4. No PR yet. Independent of the Knight recording. Existing local workshop edits are in a separate checkout and were left untouched.

Gabe requested many ground and wall props for building immersive environments. See [FD1 to FD3](../../../specs/forge-dressings/spec.md) for proposed assumptions. Keep all saved keys, collision, routes, combat and starter layouts unchanged.

The sandbox includes Forge crossings. The library already has a Grain sack, Crate, Whale ribs and single Coil of rope. The new recipes reuse existing materials and avoid replacing those keys.

## FD1 through FD4 • implementation

The palette adds 24 Ground clutter and 16 Wall hangings. All 40 are original Sculpt meshes in tools/creative/dressings.gd. The Forge prototype cache shares repeated meshes. The two modular wall faces accept hangings in ordinary placement. No wall links persist. Prop Gallery is an opt-in map with its own editable draft, sampled by middle-click. See tools/creative/README.md.

Run Godot 4.8 headless with a disposable XDG_DATA_HOME for each command.

    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=dressings --verify-dressings
    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=glassmere --verify-combat

Both targeted checks passed, with a peak of 2,553 triangles and three surfaces. The local targeted pass used a scratch copy with the shared import cache and sandbox scripts. Verification covers bounds, mesh sharing, gallery contents, search, a mixed old and new draft, pick and history, both faces of a rotated and scaled stone wall and a protected low timber wall. Full suite, live GPU visuals, manual placement and user review remain open. Do not merge or package. No existing game maps have been decorated.
