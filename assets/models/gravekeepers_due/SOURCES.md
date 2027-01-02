# Gravekeeper's Due

All original Wyrdmark geometry, generated surface maps and effects. No third-party models, scans or textures. The director approved the silhouette in draft #201. The [workshop](../../../tools/blender/WEAPONS.md) documents the environment and controls. From the game root run the following with a fresh output folder.

```
python tools/blender/weapon_workshop.py clay gravekeepers_due --out ../due-01/clay
python tools/blender/weapon_workshop.py finish gravekeepers_due --clay ../due-01/clay --out ../due-01/finished
python tools/blender/weapon_workshop.py check gravekeepers_due --root ../due-01/finished/runtime
```

Use the original approved gravekeepers_due.blend for exact source geometry. The builder adds uneven chips, tendons, loose ties and bindings in centimetre space. The export converts to metres. The current bake uses 441,576 relief faces and 36,798 indexed game triangles. The shared maps generator makes iron pitting, directional fissures and contact wear. The packed heat channels drive green light, skeletal fingers and leather lag. Keep all four runtime maps with their matching mesh. Never reuse the UV coverage cache for another mesh.

With --gravekeepers-due the Knight's Twin Regents slot previews this axe locally. Use one axe flag at a time. The --clay fixture retains the earlier grey mesh review. Neither changes inventory or combat data.
