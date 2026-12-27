# Hawmoor's two dungeon entrances, finished

**Kind:** make. **Status:** open, and first on the list. **[Gabriel]**, December 27: the owner and ChatGPT finish these two to 100% first, in high detail and high resolution. After that, the owner hopes to bring the same quality to the rest of the game.

The owner leads the design. This page only says what the game needs, so the finished models fit without rework. It replaces the entrance table in [hawmoor.md](hawmoor.md). The bell and the ferry that stand in town now are temporary. You are free to change shapes and sizes. If you do, write the new sizes in the pull request, and Claude changes the ground, the walls and the walkway to match.

## The files

Put them in `assets/models/hawmoor/`, with the build script in `tools/blender/`. One unit is 1 metre. The origin is on the ground in the middle, and the front faces +Z.

| File | What |
| --- | --- |
| `gate_saltgrave.glb` | The way down to the Salt Court, normal look |
| `gate_wispmire.glb` | The way to Wispmire Hollow, normal look |
| `gate_saltgrave_mark1.glb`, `_mark2`, `_mark3` | What each harder level adds: Mark 1 to 3, Mark 4 to 6, Mark 7 to 10 |
| `gate_wispmire_mark1.glb`, `_mark2`, `_mark3` | The same for Wispmire |

- **The harder looks add up.** Each file holds only the new parts, with the same origin as the gate. The game shows step 2 on top of step 1. Change the shape every time, not only the colour, so colour-blind players see it too.
- **Moving parts are separate objects:** `move_bell` and `move_boat`, with the origin where they hang or float. Cloth, chains and weed that sway are named `sway_...`. They turn around their origin, so put it where they hang. Extra parts that must move with the bell or the boat are named `on_bell_...` or `on_boat_...`.
- **The boat rocks along its own length.** The long side of `move_boat` must lie along its own Y axis in Blender (that is Z in the game). To lay it across the pond, turn the object, not the mesh.
- **Lights:** put an empty (a point without a shape) named `light_...` where a light belongs, at most three for each entrance **[Guess]**, not scaled. The game makes the light there and picks its colour and strength, because they change with the Mark.
- **Water, mist and drips:** Claude makes these in the game. Show what you want in a picture.

## Sizes that stand there now

| | The bell | The ferry |
| --- | --- | --- |
| Ground | 8.5 m wide, 9 m high | Pond 10 x 13.5 m |
| Way in | Stairwell 3 x 6 m, 3 m deep | Boardwalk 6.6 m long, 2.6 m wide |
| Moving part | Bell hangs from 7 m up | Boat about 10 m long, lying across the end |

## High detail, without waste

These numbers are **[Guess]**. Nobody has measured the frame rate on a real graphics card yet, so say so in the pull request if a model needs more.

- **Triangles:** up to 300,000 for each entrance and 50,000 for each harder step. This replaces the 50,000 to 60,000 asked for earlier.
- **Pictures on the surface:** 4096 x 4096 for the bell, the boat and carved stone that players stand next to. 2048 x 2048 for the rest. Colour, normal, and one picture that holds shadow, roughness and metal together. Write the total size of your new files in the pull request, because the copy for friends is close to its size limit.
- **Bake** fine carving, dents and barnacles into the normal picture. Model what changes the outline.
- **Use the shared scans** in `assets/scans` where they fit, and run `python3 tools/share_scans.py` last.
- **File size:** GitHub refuses files over 100 MB. Aim for under 40 MB each.

## What to send

1. **One entrance first,** normal look, with three pictures from the game: from across the square, from the first step, and close up on the best detail. The owner says yes, and that becomes the bar for the second one.
2. Then the second entrance, then the harder steps of both.
3. **A short recipe** in `art/hawmoor/quality.md`: how you got the look, in steps. That is what carries the quality to the rest of the game.

Put the `.import` file that Godot makes next to each model in the pull request too. If the stairwell under the bell is no longer 3 x 6 m and 3 m deep, write its new size there, so the hole in the ground matches.

Branch: `chatgpt/hawmoor-entrances`.
