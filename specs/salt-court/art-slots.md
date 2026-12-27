# Art slots: how finished art gets into the Salt Court

The Salt Court is playable with rough stand-ins. Every important thing in it has a name. Put a file with that name in the right folder and the game uses it, with no code to change. Take the file away and the stand-in is back.

**ART1.** GIVEN a file in a slot, WHEN the level loads, THEN the game shows it in place of the stand-in. **ART2.** GIVEN no file, THEN the stand-in is shown and nothing breaks. **ART3.** GIVEN a model without one of its animations, THEN that animation is skipped and the fight still works.

The code is in `scripts/scenery/art_slot.gd` and `scripts/models/art_model.gd`.

## Rules for every file

- Units are metres. Export at real size, with scale applied. Up is +Y and the front looks along **-Z** in Godot, so check it there.
- Models and props stand on y = 0 with the origin in the middle of the feet or base, unless the table says otherwise.
- `.glb`, with textures inside the file. At most 2048 x 2048 a picture (4096 for Senan). Color, normal and roughness.
- One skeleton a model. At most 400,000 triangles for a boss, 60,000 for a singer, 30,000 for a townsperson, because up to 16 stand there at once.
- The way a player gets hit is decided by the code. A shape may never look bigger or smaller than its warning on the floor.
- Celtic and drowned. Nothing Viking, no Norse letters, no snakes for hair, nobody turned to stone.

## Models: `assets/salt_court/models/<name>.glb`

Every model can have `idle` (loops), `walk` (loops), `swing` (its normal hit), `stunned` and `death`. Each attack has two more: `<attack>_windup`, which the game stretches to the cast time and then holds on its last frame, and `<attack>_hit`, which plays at its own speed when the attack lands.

| Name | Height | Attacks | What must read |
| --- | --- | --- | --- |
| `senan` | 9 m, hunched | `key` (2.2 s, a sweep of 12 m in front of him), `plug` (4 s, he pulls a chain out of the grate) | Players see mostly his legs and the key. The wind-up must read from those alone |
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

Coming in the same way, with the names in the next push: `toll_scales` (16 m high, 26 m wide), `collector`, `townsfolk_*`, `roof_deck` (20 x 14 m, flat), `plank`, `raft`, `raftman`.

## Attack effects: `assets/salt_court/effects/<name>.tscn`

A small Godot scene with particles or meshes. It is made at the place of the attack, looks along -Z, plays its first animation and is taken away after 4 seconds.

| Name | When |
| --- | --- |
| `key_sweep` | Senan's key passes: 12 m in front of him |
| `plug_pull` | The water is sucked into the grate: a half of 20 x 36 m |
| `air_burns` | Lightning sets off the gas in one half |
| `song_low`, `song_middle`, `song_high` | A singer finishes her song |

Coming: `bell_toll`, `chain_ring`, `hook_line`, `sea_wave`.

## See it in the game

`godot --path . res://scenes/salt_court_trial.tscn -- --room=senan` (or `nine`, `oran`, `dahan`).
