# FD6 • REVIEW • Last ferry and flood shelter

Gabe requested more reusable ground and wall props for Glassmere and the Sunken City. Branch chatgpt/forge-ferry extends #152 at 5fe30c6c4f9523a90de87f9084680192e5fc8ff9, including #150. [Spec](../../../specs/forge-dressings/spec.md). Review in order. Do not merge without owner approval.

Choose Prop Gallery on a fresh profile. Find the ferry on the far left and shelter on the far right. Middle-click to sample a piece, F5 to walk. Existing layouts and their Starter copies stay intact. Search Ground clutter and Wall hangings to place any of the 80 pieces on other maps. No automatic scenery edits, no imported assets, collision, emitters or new lights.

Godot 4.8 Linux headless, new save folders. In an imported disposable FP9 copy with the Forge sources from this branch, both commands passed. The first verified 80 recipes, shared mesh prototypes, bounds, draft round trip, protection, selection, undo, redo and both wall faces. Peak 2,988 triangles and 3 surfaces per prototype. The second covered both party classes and their drafts. Inspected the original meshes with vertex colors in Blender. In-game lighting, hardware frame time and human placement review remain open.

    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=dressings --verify-dressings
    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=glassmere --verify-combat

An isolated headless probe placed the same Tide lantern 50, 250 and 1,000 times. Each count used one unique mesh. Seven warm samples gave median redraw calls of 2.59, 7.90 and 31.41 ms. Matching layout writes took 0.59, 1.70 and 5.46 ms. Hit queries averaged over 20 calls in each sample took a median 0.028, 0.153 and 0.699 ms. These are noisy CPU diagnostics with other work running. They omit deferred frees and actual rendering. First compare reuse of unchanged nodes for a single move. Preserve picking, protected areas and save conflict handling. No runtime optimization shipped here.
