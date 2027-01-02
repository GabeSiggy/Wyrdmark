# Ember Sentence and Sunshard sources

All meshes, procedural texture fields and shaders are original for Wyrdmark. No external meshes, texture scans or imagery. The approved study geometry and dimensions are in tools/blender/sword_studies.py. The exported Sunshard turns half a revolution about its grip. Do not flip the UVs or reverse its normals.

## Rebuild

Run Python 3.13 with bpy 5.3, numpy, Pillow and OpenCV from the repository root. Use a fresh output directory outside the project. Keep the final directory names as written because they select the material palette. Never reuse cached atlas coverage with different UVs.

1. Run `python tools/blender/sword_studies.py ../clay`. The two saved Blender scenes contain separate named parts.
2. Run `python tools/blender/sword_forge.py ../clay ember_sentence ../bake/ember_sentence`. Repeat with sunshard in both positions. weapon_bake.py generates the relief, tangent normal and ambient occlusion at 4096 pixels. The original Reaper pipeline shares its geometry helpers.
3. Run `python tools/blender/marrow_maps.py ../bake/ember_sentence assets/models/ember_sentence`. Repeat for sunshard. The bake directory retains the 4K masters. Only the 2048 px runtime maps enter Git. ORM uses red for occlusion, green for roughness and blue for metallic. Heat uses red for the emissive field, green for the eye or coal and blue for loose grip ends.
4. Copy each baked item GLB to assets/models/<item>/blade.glb. Preserve the committed import settings. Import in Godot 4.8. Each item uses one surface with a separate shader instance per equipped copy. Check the [gallery and tests](../../specs/first-person-view/sword-shapes/README.md).
