# Hollow King

Original Wyrdmark axe drawn from the approved silhouette study. No external mesh, texture or art shipped. Surface relief, wear, inlay, eye wells, jaw light and effects generated in this repository. The source of the shapes is tools/blender/hollow_king.py.

Rebuild in the game root with Python 3.13, bpy 5.3, NumPy, OpenCV and Pillow. Keep the bake folder name hollow_king to select this palette.

```
python tools/blender/hollow_king.py .godot/sword_shapes
python tools/blender/king_forge.py .godot/sword_shapes .godot/bakes/hollow_king
python tools/blender/marrow_maps.py .godot/bakes/hollow_king assets/models/hollow_king
```

Copy .godot/bakes/hollow_king/blade.glb into assets/models/hollow_king/ and reimport in Godot 4.8 with the saved import settings. The 4096 px masters and Relief.blend stay in the bake folder. The 2048 px runtime textures are albedo, tangent normal, packed occlusion/roughness/metallic and heat (emission strength, eye mask, loose binding). The shader supplies the cold light colour.

Blender warned about Blackwood during export. The sculpt had 463,404 faces. The working mesh had 38,617 triangles before export. The GLB has 38,605 triangles, finite vertex attributes, valid indices and no zero-area faces. Godot independently reported the same final count on one surface. Inspect the handle on subsequent rebakes.
