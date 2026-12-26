# Feature spec: environment art

Dec 25, 2026. Gabriel asked for the hub, the training grounds and the dungeons to have "their environments fully fleshed out", as a first pass to tweak from, and left characters and enemies out. **[Guess]** marks a call made without Gabriel.

## Overview

Until now every place was a greybox: plain boxes that show where the walls are. This spec gives each place a look. It is a first pass. Everything can be moved, recoloured or thrown away without touching the fights.

**In scope:** Hawmoor, the Training Yard, Saltgrave Barrow, the Bog Yard, and a walk-through of Wispmire Hollow's route.

**Out of scope:** players, enemies, bosses and other characters; Cairnmoor (it only gets the new water and portals); music and ambient sound; an interior roof for the barrow.

## How it is made

Since 2026-12-25 the scenery is **semi-realistic** (Gabriel: "semi realistic graphics", ignore the laptop, and "I LOVE the environments now!!" after the first test room). It is built from **photo scans**: free pictures and models made by photographing real stone, wood, sand and plants. A scan has a colour picture and pictures of its bumps, its shine and its height.

- **Shapes** are still laid out by short pieces of code, called **props**, so a house or vow stone can be tweaked with a number. Their edges are rounded and they wear a scan.
- **Walls** are pushed in and out by the scan's height picture, so each stone really stands out.
- **Rocks, cliffs, barrels, chests, fallen wood and ferns** are scanned models.
- **Grass and reeds** are real blades. Leaves are cut out of scanned pictures.
- **Colour names material.** In code a colour's fourth number says what it is made of (`Sculpt.Stuff`: stone, wood, sand, bronze and so on). What each material looks like is data, in `data/scenery/stuff/*.tres`.

The old flat-coloured low-poly look is gone.

| What | Where |
| --- | --- |
| Which scans we use, and the tool that downloads them | `tools/scans.json`, `tools/fetch_scans.py` |
| The scans themselves, with a list of sources | `assets/scans/`, `assets/scans/SOURCES.md` |
| How each material and scanned model looks: size, tint, moss, damp | `data/scenery/stuff/*.tres`, `data/scenery/models/*.tres` |
| The pictures-to-surface programs (**shaders**) | `assets/scenery/*.gdshader` |
| Turning downloaded models into small game models | `tools/blender/scan_props.py`, `tools/blender/leaf_cards.py` |
| The pen that draws triangles into one big mesh | `scripts/scenery/sculpt.gd` |
| The props: house, boat, standing stone, dead tree… | `scripts/scenery/props.gd`, `court_props.gd` |
| Vow and ogham letter shapes | `scripts/scenery/runes.gd` |
| Sky, water, grass, mist, lamps, birds | `scripts/scenery/scenery.gd` |
| What stands where in each place | `scripts/scenery/runewick_scenery.gd`, `yard_scenery.gd`, `saltgrave_scenery.gd`, `wispmire_scenery.gd` |
| Sky colours, sunlight and fog of each place (a **mood**) | `data/scenery/*.tres` |

**To change a colour yourself:** in Godot's *FileSystem* panel open `data/scenery/`, double-click a mood such as `runewick.tres`, change a colour in the *Inspector* on the right, press **Ctrl+S**, then **F5**. For more moss on stone, do the same with `moss` in `data/scenery/stuff/stone.tres`.

**To add a scan:** add a line to `tools/scans.json`, run `python3 -I tools/fetch_scans.py`, then `python3 tools/scan_imports.py`, and open the project in Godot once so it reads the new pictures. Delete what you end up not using before you commit, because the repo keeps every picture forever.

## The look of each place

| Place | Idea | Colours | Made of |
| --- | --- | --- | --- |
| Hawmoor | A safe harbour at dusk with northern lights | Warm lamps on cool blue | Quay, jetties, round-bellied boats, round thatched houses, market stalls, the Oathtree, stone circle |
| Training Yard | A ring fort on a clear morning | Fresh green and pale wood | Palisade, straw dummies, weapon racks, tide pool, camp |
| Saltgrave Barrow | From a wreck beach down to a king's ship grave | Sand, then drowned blue, then green, violet and cold blue | Wrecks, whale bones, burial shelves, stone circle, carved chamber, broken causeway, burial ship |
| Wispmire Hollow | A bog that leads you astray, then a court under the hill | Brown and moss, then violet | Causeway, reeds, dead trees, leaning ogham stones, turf cutting, fairy ring, burial pool, mirrors, root-held hall |

## Requirements

### Shared rules

- **E1 Every place is dressed.** GIVEN any level in scope, WHEN it loads, THEN it has scenery, one sky and one air setting, and no bare greybox walls.
- **E2 Gaming PC budget.** GIVEN any level in scope, THEN its scenery stays inside the limits in `tests/scenery_shots.json` (`rules`): number of lamps, triangles and separate meshes in the whole level. The sun or moon, fires and strong lamps cast shadows, at most 8 lamps at once near the player. Far lamps switch off. \[Guess: 60 frames per second at 1440p on Gabriel's PC. **Frame rate has never been measured on a real graphics card.**\]
- **E3 Moods are data.** Sky, sunlight, fog and colour strength of a place live in `data/scenery/*.tres`.
- **E4 Warnings win.** GIVEN a boss room, THEN no scenery sticks up more than 6 cm inside the fighting area, floors have no red or orange, and ground warnings are drawn on top of water.
- **E5 The air changes as you walk.** GIVEN Saltgrave Barrow or Wispmire Hollow, WHEN the player walks from one area to the next, THEN the sky, light and fog blend from one mood to the next with no jump. Everything in a mood file blends except the direction of the sun, which comes from the first mood.
- **E6 Extra scenery switch.** GIVEN the settings menu, WHEN the player turns **Extra scenery** off, THEN grass, smoke, mist, birds, lamp glow, light beams and soft corner shading are hidden at once, and the choice is saved.
- **E7 Fights don't move.** GIVEN this pass, THEN walls, cover, water, spawn points and portals stay where the level scripts had them. New collision is only added at the edge of a map, and on big props outside the fights (tents, carts, the burial ship), so you don't walk through them.
- **E8 Themes stay home.** Wreck and tide pieces belong to Saltgrave, and bog and fae pieces to Wispmire. The hub and yard use world-wide pieces (vows, wood, stone).
- **E9 Free to ship.** GIVEN any downloaded surface or model, THEN it is CC0 (free for any use, no credit needed), listed in `tools/scans.json`, fetched by `tools/fetch_scans.py` and named in `assets/scans/SOURCES.md`. Nothing with other terms goes in this public repo, so no Megascans.
- **E16 Alive, not still.** GIVEN any outdoor place with grass, THEN gusts of wind visibly cross it, and grass, leaves and flags all follow the same gust. Cloud shadows drift over the ground where the mood asks for them.
- **E17 Grounded, not grey.** Surfaces keep the muted colours of the scans. Vivid colour comes from light: fire, moon, sky and vows. No place is mostly black. The skies stay as they are, Gabriel loves them.
- **E20 Real sizes.** GIVEN a scan, THEN it is laid at about the size it has in real life, within about 30%.
- **E21 Nothing floats, nothing is clean.** GIVEN a wall or prop that meets the ground, THEN there is dirt, rubble, a base stone, damp or moss.
- **E22 One idea per light.** GIVEN an area, THEN it has one main light and one contrasting light, such as warm fire against a cold moon, with little light from nowhere.
- **E23 No flat glow.** Fires, coals and candles use the fire shader and a warm light. Coloured magic glow is kept for vows, class effects and warnings.
- **E24 Judge it in the real renderer.** Pictures for review come from Forward+ (Godot's full renderer), never from the simple one.

### Running smoothly

Added 2026-12-26, after measuring what a frame draws. A **triangle** is the smallest piece of a 3D shape. A **draw call** is one order from the processor to the graphics card. Fewer of both is faster. Nothing here should be visible.

- **E25 Costs can be measured.** GIVEN any level, WHEN the `perf` test runs (see *How it is checked*), THEN it prints the triangles, draw calls and memory at the spots in `tests/perf_spots.json`, and can say what one part costs.
- **E26 Lamps rest.** GIVEN a lamp with nothing moving in its light, THEN its shadows are drawn once and kept. So a scenery shader never uses `TIME` in the same file as `discard` (Godot then thinks the shape moves), and cloth and leaves cast shadows from the sun only.
- **E27 Blocks.** GIVEN a Sculpt with more than 6,000 triangles that casts shadows, THEN it is cut into blocks of 22 metres, so the camera and each shadow only draw the blocks they reach.
- **E28 Walls hide.** GIVEN a scanned wall higher than 3.5 metres, THEN what stands behind it isn't drawn. The broken top of a wall doesn't count, because you can see past it.
- **E29 Plain far away.** GIVEN a scanned wall or pebbles further than 26 metres from the camera, THEN a version with fewer triangles is shown.
- **E30 Simple shadows.** GIVEN scenery made in code with more than 400 triangles, THEN one plain copy without materials casts its shadow, at most 4 cm off. The copies are made on other processor cores after the level opens, so they add almost nothing to loading; until one is ready, the scenery casts its own shadow. Loose coins cast none.

### Places

- **E10 Hawmoor.** GIVEN a player arrives, THEN they can see the harbour, the Oathtree and the drowned bell at the end of the street from the quay, and every shop and bench is a different shape you can recognise.
- **E11 Training Yard.** GIVEN the yard, THEN a palisade shows where it ends, and each practice area has its own ground.
- **E12 Straw dummies.** Training dummies look like straw dummies, and the ones that hit back look different from the ones that don't.
- **E13 Saltgrave Barrow.** GIVEN the seven areas, THEN each has its own colours and landmark, so a player can say where they are from one look.
- **E18 Six ways in** (2026-12-25). GIVEN any of the barrow's six starting spots, THEN it has its own landmark and light, and only that spot's areas are built, so the other five cost nothing.
- **E19 Mountains** (Gabriel, 2026-12-25: "more detail"). GIVEN a far mountain, THEN it is a range and not a cone: jagged crests, shoulders, gullies and ridges, dark rock on steep faces, snow by height and slope, and woods at its foot where the land is green.
- **E25 Cairnmoor.** GIVEN a player arrives on the Hubward Road, THEN they see the Vow Stone on its hill in the north, the Shieling ahead, the sea in the east and the hills in the west. Each of the five spots can be told apart from one look. A ring of white stones shows how far a cairn's shelter reaches.
- **E26 The moor's weather shows.** GIVEN a squall starts or ends, THEN sky, light and air blend to the storm or back within a few seconds. GIVEN the Shieling is lost, THEN its roof is burnt rafters and fire until the next raid begins.
- **E14 Readable bog ground.** GIVEN a bog, THEN peat is dark brown, pools are dark water with reeds, and stone is pale flagstones.
- **E15 Wispmire walk-through.** GIVEN the Wispmire portal in Hawmoor, WHEN a player walks in, THEN they can walk the whole route, from the Mirefoot to the Court Under the Hill, with bog ground and fog working. Its enemies and bosses are in since 2026-12-26 (Wispmire spec, WT3 to WT8). A portal at each end leads home. \[Guess: sizes are a first try and may change when the fights are built.\]

## Quality bar

Gabriel, Dec 25, 2026: aim for a "Triple I" game (a top-end indie) with "polished, vivid and immersive graphics", one that impresses a friend. This pass is a step toward it, not there yet. What gives the look, cheapest first:

- Surfaces are photo scans with real bumps, damp near the ground and moss on ledges.
- Fires flicker, throw sparks and cast moving shadows.
- Water is clear at the shore and deep in the middle, with a ragged shoreline.
- Beams of light are real spotlights shining through fog.
- Each area has its own sky. The sky also colours the shadows.

## How it is checked

- `bash tests/check.sh scenery-runewick scenery-yard scenery-barrow scenery-bog scenery-hollow` checks E1 to E4, E6 and E9 in each level.
- `unit` checks E26, E27 and E30.
- What a place costs (E25), on a computer with a graphics card or with `xvfb-run -a` in front: `godot --path . --rendering-driver vulkan res://scenes/runewick.tscn -- --autotest=perf`. Add `--compare` to see what the sun, lamps, people and scenery each cost, `--party=5` for a full party, `--quality=0` for Low.
- By eye: every boss room and the busiest floors with one warning of each colour on them.
- `unit` checks that the setting saves and that the pen draws what it says.
- Looks are checked by eye: `verify-wyrdmark` explains how to take the pictures and how to draw test warnings on the floors.

## Design review

Dec 25, 2026. Checked against the design review and level design checklists of [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios), an open-source set of game design agents. Nothing from this project was sent to them. Another thread of this project also reviewed the code and pictures.

| Question | Answer |
| --- | --- |
| Do neighbouring areas feel different? | Yes. Each area has its own sky and light colour, and the change blends as you walk (E5). |
| Can you find your way without a map? | Yes. Each area has one big landmark: the whale bones, the stone circle, the burial ship, the fairy ring. |
| Can a colour-blind player tell things apart? | Portals have a name as well as a colour. Peat, pools and stone differ in texture and edge as well as colour. Nobody colour-blind has tried it yet. |
| Can you get stuck? | A test walked a player into the big props and found carts, ships and stones you could walk through. Fixed (E7). |
| Can scenery hide a warning? | Checked with every warning colour on the boss floors, also from the player's camera (E4). Not yet checked together with the new spenders' ground circles. |
| Does it work in the simple graphics mode for slow laptops? | Not checked since the scans came in. The gaming PC is the target now. |

## Tasks

- **ET1** The kit: pen, props, vows, water, sky, moods. (E2, E3, E9) *Built.*
- **ET2** Hawmoor. (E10) *Built.*
- **ET3** Training Yard. (E11, E12) *Built.*
- **ET4** Saltgrave Barrow. (E4, E5, E13) *Built.*
- **ET5** Bog Yard and Wispmire walk-through. (E14, E15) *Built.*
- **ET9** Every place redone with photo scans. (E2, E9, E17, E20 to E24) *Built.*
- **ET10** Running smoothly. (E25 to E30) *Built.*
- **ET6** Gabriel's tweaks after the first look.
- **ET7** Cairnmoor. (E25, E26) *Built with plain stand-ins; art request `cairnmoor`.*
- **ET8** Sounds of each place: gulls, waves, wind, drips.

## Open questions for Gabriel

- [x] The skies are now bolder: gold over the cove, violet over Morrigh and the fae court. Too much, or right? **Gabriel, 2026-12-25: "The skies look great!"**
- [ ] Hawmoor is always dusk with northern lights. Keep it, or should it be daytime?
- [ ] The barrow is open to the sky, so the camera never bumps into a roof. Would you rather have a closed, darker barrow with a camera that zooms in?
- [x] Is the low-poly look right? **Gabriel, 2026-12-25: no, semi-realistic.** Built with free scans.
- [x] Wispmire Hollow is open to walk through. Keep it open, or close it until its fights exist? **Its fights exist since 2026-12-26, so it stays open.**
- [ ] Is Cairnmoor next, or sounds, or more detail in one place you like?
- [ ] How does it run on your gaming PC? It was only tested without a real graphics card.
