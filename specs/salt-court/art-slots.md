# Art slots: how finished art gets into the Salt Court

The Salt Court is playable with rough stand-ins. Every important thing in it has a name. Put a file with that name in the right folder and the game uses it, with no code to change. Take the file away and the stand-in is back.

**ART1.** GIVEN a file in a slot, WHEN the level loads, THEN the game shows it in place of the stand-in. **ART2.** GIVEN no file, THEN the stand-in is shown and nothing breaks. **ART3.** GIVEN a model without one of its animations, THEN that animation is skipped and the fight still works.

The code is in `scripts/scenery/art_slot.gd` and `scripts/models/art_model.gd`.

## Rules for every file

- Units are metres. Export at real size, with scale applied. Up is +Y and the front looks along **-Z** in Godot, so check it there.
- Models and props stand on y = 0 with the origin in the middle of the feet or base, unless the table says otherwise.
- `.glb`, with textures inside the file. At most 2048 x 2048 a picture (4096 for Senan). Color, normal and roughness.
- Last step: run `python3 tools/share_scans.py`. Pictures that are also in `assets/scans` are taken out of the file and shared, so the game stores each one once.
- One skeleton a model. At most 400,000 triangles for a boss, 60,000 for a singer, 30,000 for a townsperson, because up to 16 stand there at once.
- The way a player gets hit is decided by the code. A shape may never look bigger or smaller than its warning on the floor.
- Celtic and drowned. Nothing Viking, no Norse letters, no snakes for hair, nobody turned to stone.

## Models: `assets/salt_court/models/<name>.glb`

Every model can have `idle` (loops), `walk` (loops), `swing` (its normal hit), `stunned` and `death`. Each attack has two more: `<attack>_windup`, which the game stretches to the cast time and then holds on its last frame, and `<attack>_hit`, which plays at its own speed when the attack lands.

| Name | Height | Attacks | What must read |
| --- | --- | --- | --- |
| `senan` | 9 m, hunched | `key` (2.2 s, a sweep of 12 m in front of him), `plug` (5 s, he pulls a chain out of the grate) | Players see mostly his legs and the key. The wind-up must read from those alone |
| `singer_low` | 2.4 m, wide, bent | `sing` (10 s) | Walks. Lullaby, heavy and slow |
| `singer_middle` | 2.2 m | `sing` (6 s) | Glides, one hand held out |
| `singer_high` | 3 m, thin | `sing` (8 s) | Floats up to 1.5 m, the game lifts her. A shape key called `scream`: 0 is calm, 1 is eyes huge and hair in a 2 m ring |
| `oran` | 3 m, thin, robed | `ledger_slam`, `all_debts_due` (he rings his bell) | A lone tall man, not a giant |
| `dahan` | 5 m, lean | `chain_sweep`, `gate_hook`, `leap`, `cut_plank`, `shut_it` | The hook and the chain show where the attack goes |

## Props: `assets/salt_court/props/<name>.glb`

| Name | Size | Notes |
| --- | --- | --- |
| `sluice_wheel` | 2.6 m across | Origin at the hub. It turns round its own axle, copy the stand-in's direction |
| `sluice_plate` | 1.9 x 1.9 m, 8 cm thick | The hidden pressure plate: one worn flagstone, easy to miss |
| `sluice_teeth` | 1.6 m high, along the channel | Iron teeth that lift before the water moves |
| `sluice_pipe` | 5.2 m across | In the back wall. Origin at the middle of the opening's back |
| `sluice_pillar` | 17 m high, 1.4 m thick | |
| `choir_outer_pillar` | 22 m high, 1.6 m thick | 16 round the edge |
| `choir_pillar`, `choir_pillar_broken` | 15 m and 7 m high, 2.2 m thick | Players hide behind these. Keep them solid and just as thick |
| `toll_scales` | 16 m high, 26 m wide | Origin at the foot of the post, the front towards the yard (+Z). Three separate parts named `beam` (origin at its middle, 15 m up), `pan_left` and `pan_right` (12 m to each side, 5 m up, with their chains). The game tips them as weights land. The post is at most 2.2 m thick at players' height |
| `toll_plate` | 3.6 m across, 6 cm thick | Bronze, flat. The game makes it glow |
| `roof_deck` | 20 m along x, 14 m along z | One file, used four times. Flat on top, and the top is at y = 0. The house goes 9 m down into the sea. A part named `loose_slates` lifts when the roof is about to sink |
| `plank` | 2.4 m wide, 9.2 m long along z | Origin in the middle, top about 10 cm above it |
| `raft` | 4 m wide, 5 m long | Origin at the waterline. Leave the middle free for the Raftman. Parts named `rope_1`, `rope_2` and `rope_3` are his ropes, and the game hides each one he uses |

### The city itself (layout LY1 and LY5)

These make the city look the way it does, so they come first. Rooms and maps: [layout.md](layout.md).

| Name | Size | Notes |
| --- | --- | --- |
| `tenement_4`, `tenement_6`, `tenement_8` | 8.4 x 8.4 m on the ground. Walls 14.4, 21.6 and 28.8 m high, the roof on top of that | Used about 200 times in all, so at most 15,000 triangles each. The front looks along **+Z**, but every side can be seen. The base is 0.8 m under the street. Nothing below 4 m may stick out more than 0.2 m: the alleys are only 5.6 m wide. Stone below, timber on top, drowned |
| `sea_pier`, `sea_pier_broken` | 72 m and about 45 m high, 12 m thick | 18 stand in the sea round the city. The waterline is 1.5 m above the base |
| `sea_arch` | About 43 m between its feet, along X | Joins two piers. Origin in the middle between the feet, about 30 m above the sea |
| `colossus` | 44 m high, at most 11 m thick at the foot | Two hooded kings beside the market. They look along **+Z**. No Viking helmets, no beards in braids |
| `crown_pillar`, `crown_pillar_broken` | 34 m and 17 m high, 3 m thick | Eight round the king's well, like the points of a crown |
| `belfry` | 66 m high | Stands over the bell tower. Four legs, 11.4 m from the middle on the diagonals and 2.8 m thick. Keep 9 m round the middle free up to 40 m: the climbing stair and the bell are there |
| `great_ship` | 30 m long, along X | Half built, in the dry dock behind Brannoc's yard. Keel at y = 0. Round Celtic hull, no longship |
| `yard_ship` | 9 x 3.2 m, mast up to 6 m | A whole ship, upright, bow towards -Z. It must hide a player who stands behind it |
| `yard_piece_1`, `yard_piece_2`, `yard_piece_3` | 2.5 to 3.5 m | Torn pieces of that ship: a side, the bow, the mast. They tumble, so the middle is at the origin |
| `yard_crane` | 11 m high | Timber, its arm over the berth towards +X |

## People: also in `assets/salt_court/props/`, or in `models/`

They are props with a skeleton, so they can move. Same rules as models: real size, feet on y = 0, looking along -Z, and any animation that is missing is skipped.

| Name | Height | Animations |
| --- | --- | --- |
| `townsfolk_1` to `townsfolk_6` | 1.6 to 1.9 m | `idle`, `walk`, `swing`, `kneel_windup` (0.6 s, he drops to his knees and stays there). Give eyes and lantern a material named `MoodGlow`: the game turns it blue when calm and orange when they attack. One file is enough to start, and the yard uses all it finds |
| `collector` | 1.9 m | `idle`, `walk` with a heavy weight in his arms, `death` |
| `raftman` | 1.8 m | `idle`, `throw_hit` (he throws a rope) |

## Attack effects: `assets/salt_court/effects/<name>.tscn`

A small Godot scene with particles or meshes. It is made at the place of the attack, looks along -Z, plays its first animation and is taken away after 4 seconds.

| Name | When |
| --- | --- |
| `key_sweep` | Senan's key passes: 12 m in front of him |
| `plug_pull` | The water is sucked into the grate: a half of 20 x 36 m, 20 along x. Origin at the middle of the half, and +X always points at the grate |
| `air_burns` | Lightning sets off the gas in one half |
| `song_low`, `song_middle`, `song_high` | A singer finishes her song |
| `bell_toll` | Oran's bell rings out from him, over 22 m |
| `chain_ring` | Dahan's chain goes round him: a ring from 5 to 10 m. Inside 5 m is safe, so leave it empty |
| `hook_line` | Dahan's hook flies out: 24 m long and 2 m wide, starting at y = 0 under him. The game shortens it when it catches someone |
| `sea_wave` | The wave crosses a roof: 20 m wide, and it runs 14 m along -Z from the edge where it starts. The game stretches it to fit when it runs the long way |

## See it in the game

`godot --path . res://scenes/salt_court_trial.tscn -- --room=senan` (or `nine`, `oran`, `dahan`).
