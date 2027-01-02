# Wyrdmark weapon workshop

Start every new weapon with this page. Use the same scale checks, surface quality and proof. Give each weapon its own silhouette, fastening, grip, counterweight and motion.

## Visual benchmark

[Hollow King](../../docs/handover/active/hollow-king.md) is the director-approved finish. [Gravekeeper's Due](../../docs/handover/active/gravekeepers-due.md) has an approved shape and a [material review](../../docs/handover/active/gravekeepers-finish.md). Approval of a look does not authorize a merge.

![Hollow King beside Senan](../../specs/first-person-view/hollow-king/hollow_king-finished-eye.jpg)
![In hand and close up](../../specs/first-person-view/hollow-king/hollow_king-finished-poses.jpg)

1. **Brief.** Describe what the weapon once was, where the weight sits and how the wielder uses it. Pick a distinctive outline and two secondary details that read at arm's length. Original work or documented CC0 only. Record sources and approvals. Keep the dark Celtic fairy-tale character. Avoid generic jewels, repeated wraps and neon borders.
2. **Clay approval.** Block in mass and empty space, then the hand contact, edge thickness, bevels, uneven grind and visible fasteners. Check the player view, side and distant outline at 8 m. Show grey clay and wait for the director before detailing a new design. Save the approved named-part scene.
3. **Sculpt and bake.** Preserve the pivot and silhouette. Model details that break the outline. Bake fine relief and pores. Pick three or four wear stories such as bright cutting edges, recessed soot, polished grip leather and bone cracks. Vary roughness locally. Keep cavities dark. Check metal under cool dungeon light, warm firelight and overcast daylight.
4. **Motion.** Keep the grip attached through windup, impact and recovery. Let the head lag behind the hands. A heavy cut travels through the reticle and can leave the frame. Thrusts travel toward it. Check the leading face on both horizontal swings and overhead. Keep the target visible at rest. Give each magical weapon its own quiet idle, edge trail, hit response and cooldown. Light should escape through cavities or seams.
5. **Proof.** Use the actual first-person camera, also inspect the world mount, front, side, close details and beside an enemy. Record idle, swing, contact and recovery. Compare with the goal, name five visible differences, revise and recapture. Separate visual previews from actual unlocks. Report exact tests, untested cases and any export warnings. Use a draft chatgpt/ PR. Never merge without director approval.

## Reproduce in a new workspace

From the game root on Windows x64 use Python 3.13 and Godot 4.8. Use an isolated environment with the [recorded versions](requirements-weapons.txt). Example for the already approved axe in PowerShell.

```powershell
py -3.13 -m venv ../weapon-env
$python = "../weapon-env/Scripts/python.exe"
& $python -m pip install -r tools/blender/requirements-weapons.txt
& $python tools/blender/weapon_workshop.py clay hollow_king --out ../hk-01/clay
& $python tools/blender/weapon_workshop.py finish hollow_king --clay ../hk-01/clay --out ../hk-01/finished
& $python tools/blender/weapon_workshop.py check hollow_king --root ../hk-01/finished/runtime
& $python tools/blender/weapon_workshop.py check
```

Use a fresh output path each time. The tool stages files outside the game. It never installs assets or changes inventory. The last command checks all registered runtime sets in the current checkout. A failing legacy item is reported separately. Inspect the staged GLB and four maps before copying them into assets/models/<key>. Keep .import files, reimport and verify in Godot. The two greatswords share a clay generator that emits both shapes. Only the chosen sword is finished.

| Key | Shape and bake | Specifics |
| --- | --- | --- |
| hollow_king | hollow_king.py → king_forge.py | [Sources](../../assets/models/hollow_king/SOURCES.md), 38,605 triangles in approved export |
| ember_sentence | sword_studies.py → sword_forge.py | Open, damaged double blade, 43,672 triangles |
| sunshard | sword_studies.py → sword_forge.py | Equal flares, dragon eyes on right, 41,905 triangles |
| marrow | marrow_clay.py → marrow_forge.py → marrow_budget.py | Reaper uses a different origin and scale. Reduce the fresh bake once to 72,000 using the bundled Windows meshoptimizer.dll. The older 84,210 version fails the budget. |
| gravekeepers_due | gravekeepers_due.py → due_forge.py | 36,798 triangles. Bone mask drives the fingers, loose mask drives straps |

## Adding a recipe

- Register the key, generator, forge and exported name in [weapon_workshop.py](weapon_workshop.py). Start with no forge. The clay generator receives an output directory. The forge receives the approved scene directory and a fresh bake directory. Keep the named parts editable. Never reuse coverage.npz across UV layouts.
- Reuse clay_forms.py and weapon_bake.py. For the sword and axe studies, model in centimetres along +X. The main palm sits at zero and the second palm at −21.4 cm. Export (−z, y, x) × 0.01 before glTF axis conversion. Confirm orientation on both rigs. Sunshard deliberately rolls 180° around its haft. Fit other weapon families to their own sockets.
- Explicitly define the material groups and palette in marrow_maps.py before enabling finish. Unknown names fall back to Reaper. The bake folder name selects the palette. Save Relief.blend, the raw mesh, NORMAL.png, AO.png, atlas.npz and all 4096 px masters outside the import tree. Preserve the approved clay .blend and checksum the archive. Bake again after changing geometry.
- Runtime convention is one indexed surface under 75,000 triangles, four 2048 px textures with mipmaps. Albedo uses colour sampling, normal uses tangent space, ORM packs occlusion, roughness and metallic in RGB. Heat packs emission strength, eye or core and loose binding mask. Use linear sampling for data. Check intra-material variation visually. A global channel range alone cannot prove it.
- Follow scripts/models/forged_swords.gd for shared mesh data and separate material instances. Inspect class_model.gd, eye_weapon.gd and marrow_wake.gd for the two mounts, anchors and effects. Preserve combat timing. Check any new cosmetic against W1 and the complete equipped character budget. Geometry count alone cannot predict frame time.
- Run the [Godot captures](../../specs/first-person-view/sword-shapes/README.md) with an isolated profile. Append --hollow-king, --sun or --gravekeepers-due as appropriate. For clay, place the generated study GLB at .godot/sword_shapes/<key>.glb and append --clay. Reaper uses tests/autotest_marrow.gd. Run targeted checks, the unit suite and full bash tests/check.sh in CI. Check multiplayer visibility and performance separately before release.

## Preserve the approved version

Keep the accepted GLB, maps and import settings together. A fresh Hollow King clay build produced 38,623 triangles versus 38,605 approved and Blender repeated its Blackwood warning. Recreating the process does not guarantee an identical mesh or UV layout. Never pair an old atlas with a fresh mesh. Recheck the export in Godot and keep the accepted set intact until its replacement passes review.
