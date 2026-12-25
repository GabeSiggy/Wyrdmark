# Feature spec: environment art

Dec 25, 2026. Gabriel asked for the hub, the training grounds and the dungeons to have "their environments fully fleshed out", as a first pass to tweak from, and left characters and enemies out. **[Guess]** marks a call made without Gabriel.

## Overview

Until now every place was a greybox: plain boxes that show where the walls are. This spec gives each place a look. It is a first pass. Everything can be moved, recoloured or thrown away without touching the fights.

**In scope:** Runewick, the Training Yard, Saltgrave Barrow, the Bog Yard, and a walk-through of Wispmire Hollow's route.

**Out of scope:** players, enemies, bosses and other characters; Cairnmoor (it only gets the new water and portals); music and ambient sound; an interior roof for the barrow.

## How it is made

There are no downloaded models. Every rock, longhouse and rune stone is drawn by a short piece of code, called a **prop**, out of a few flat-coloured triangles ("low-poly"). This is a **[Guess]**, and the reasons are:

- It costs nothing and has no licences to track.
- Every place shares one style, and runes and ogham letters can be real carvings.
- A change is a number or a colour, so tweaks are quick. For example: "make the roofs steeper".

The other choice was a free asset pack (such as Kenney or Quaternius). We can still swap single props for pack models later.

| What | Where |
| --- | --- |
| The pen that draws triangles into one big mesh | `scripts/scenery/sculpt.gd` |
| The props: longship, longhouse, standing stone, dead tree… | `scripts/scenery/props.gd` |
| Rune and ogham letter shapes | `scripts/scenery/runes.gd` |
| Sky, water, grass, mist, lamps, birds | `scripts/scenery/scenery.gd` |
| What stands where in each place | `scripts/scenery/runewick_scenery.gd`, `yard_scenery.gd`, `saltgrave_scenery.gd`, `wispmire_scenery.gd` |
| Sky colours, sunlight and fog of each place (a **mood**) | `data/scenery/*.tres` |

**To change a colour yourself:** in Godot's *FileSystem* panel open `data/scenery/`, double-click a mood such as `runewick.tres`, change a colour in the *Inspector* on the right, press **Ctrl+S**, then **F5**.

## The look of each place

| Place | Idea | Colours | Made of |
| --- | --- | --- | --- |
| Runewick | A safe harbour at dusk with northern lights | Warm lamps on cool blue | Quay, jetties, longships, turf-roofed longhouses, market stalls, rune-stone square, stone circle |
| Training Yard | A ring fort on a clear morning | Fresh green and pale wood | Palisade, straw dummies, weapon racks, tide pool, camp |
| Saltgrave Barrow | From a wreck beach down to a king's ship grave | Sand, then drowned blue, then green, violet and cold blue | Wrecks, whale bones, burial shelves, stone circle, carved chamber, broken causeway, burial ship |
| Wispmire Hollow | A bog that leads you astray, then a court under the hill | Brown and moss, then violet | Causeway, reeds, dead trees, leaning ogham stones, turf cutting, fairy ring, burial pool, mirrors, root-held hall |

## Requirements

### Shared rules

- **E1 Every place is dressed.** GIVEN any level in scope, WHEN it loads, THEN it has scenery, one sky and one air setting, and no bare greybox walls.
- **E2 Laptop budget.** GIVEN any level in scope, THEN its scenery stays inside the limits in `tests/scenery_shots.json` (`rules`): number of lamps, triangles and separate meshes. Lamps cast no shadows and switch off far away. The only shadow light is the sun or moon.
- **E3 Moods are data.** Sky, sunlight, fog and colour strength of a place live in `data/scenery/*.tres`.
- **E4 Warnings win.** GIVEN a boss room, THEN no scenery sticks up more than 6 cm inside the fighting area, floors have no red or orange, and ground warnings are drawn on top of water.
- **E5 The air changes as you walk.** GIVEN Saltgrave Barrow or Wispmire Hollow, WHEN the player walks from one area to the next, THEN the sky, light and fog blend from one mood to the next with no jump. Everything in a mood file blends except the direction of the sun, which comes from the first mood.
- **E6 Extra scenery switch.** GIVEN the settings menu, WHEN the player turns **Extra scenery** off, THEN grass, smoke, mist, birds, lamp glow, light beams and soft corner shading are hidden at once, and the choice is saved.
- **E7 Fights don't move.** GIVEN this pass, THEN walls, cover, water, spawn points and portals stay where the level scripts had them. New collision is only added at the edge of a map, and on big props outside the fights (tents, carts, the burial ship), so you don't walk through them.
- **E8 Themes stay home.** Wreck and tide pieces belong to Saltgrave, and bog and fae pieces to Wispmire. The hub and yard use world-wide pieces (runes, wood, stone).
- **E9 Nothing borrowed.** All scenery is made in this repo. The one picture file, `assets/scenery/grain.png`, comes from `tools/make_scenery_grain.py`.

- **E16 Alive, not still.** GIVEN any outdoor place with grass, THEN gusts of wind visibly cross it, and grass, leaves and flags all follow the same gust. Cloud shadows drift over the ground where the mood asks for them.
- **E17 Vivid, never grey.** Shadows take their colour from the sky. No place is mostly black, and none is dulled to look serious.

### Places

- **E10 Runewick.** GIVEN a player arrives, THEN they can see the harbour, Rune Square and the Portal Circle's glow from the quay, and every shop and bench is a different shape you can recognise.
- **E11 Training Yard.** GIVEN the yard, THEN a palisade shows where it ends, and each practice area has its own ground.
- **E12 Straw dummies.** Training dummies look like straw dummies, and the ones that hit back look different from the ones that don't.
- **E13 Saltgrave Barrow.** GIVEN the seven areas, THEN each has its own colours and landmark, so a player can say where they are from one look.
- **E18 Six ways in** (2026-12-25). GIVEN any of the barrow's six starting spots, THEN it has its own landmark and light, and only that spot's areas are built, so the other five cost nothing.
- **E19 Mountains** (Gabriel, 2026-12-25: "more detail"). GIVEN a far mountain, THEN it is a range and not a cone: jagged crests, shoulders, gullies and ridges, dark rock on steep faces, snow by height and slope, and woods at its foot where the land is green.
- **E14 Readable bog ground.** GIVEN a bog, THEN peat is dark brown, pools are dark water with reeds, and stone is pale flagstones.
- **E15 Wispmire walk-through.** GIVEN the Wispmire portal in Runewick, WHEN a player walks in, THEN they can walk the whole route, from the Mirefoot to the Court Under the Hill, with bog ground and fog working and no enemies. A portal at each end leads home. \[Guess: sizes are a first try and may change when the fights are built.\]

## Quality bar

Gabriel, Dec 25, 2026: aim for a "Triple I" game (a top-end indie) with "polished, vivid and immersive graphics", one that impresses a friend. This pass is a step toward it, not there yet. What gives the look, cheapest first:

- Stone and wood blocks have worn, lighter edges and a little relief, both worked out by the graphics card from one small picture.
- Water is clear at the shore and deep in the middle, with a ragged shoreline.
- Beams of light and lamp glow are see-through shapes, not real lights, so they cost little.
- Each area has its own sky. The sky also colours the shadows.

## How it is checked

- `bash tests/check.sh scenery-runewick scenery-yard scenery-barrow scenery-bog scenery-hollow` checks E1 to E4 and E6 in each level.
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
| Does it work in the simple graphics mode for slow laptops? | Yes. Nine views of the four main places were looked at in it. It is a little darker, and all scenery shows. |

## Tasks

- **ET1** The kit: pen, props, runes, water, sky, moods. (E2, E3, E9) *Built.*
- **ET2** Runewick. (E10) *Built.*
- **ET3** Training Yard. (E11, E12) *Built.*
- **ET4** Saltgrave Barrow. (E4, E5, E13) *Built.*
- **ET5** Bog Yard and Wispmire walk-through. (E14, E15) *Built.*
- **ET6** Gabriel's tweaks after the first look.
- **ET7** Cairnmoor.
- **ET8** Sounds of each place: gulls, waves, wind, drips.

## Open questions for Gabriel

- [x] The skies are now bolder: gold over the cove, violet over Morrigh and the fae court. Too much, or right? **Gabriel, 2026-12-25: "The skies look great!"**
- [ ] Runewick is always dusk with northern lights. Keep it, or should it be daytime?
- [ ] The barrow is open to the sky, so the camera never bumps into a roof. Would you rather have a closed, darker barrow with a camera that zooms in?
- [ ] Is the low-poly look right, or do you want it chunkier (AdventureQuest 3D) or softer (Fellowship)?
- [ ] Should code-built props stay, or do you want to try a free asset pack for some things, such as houses?
- [ ] Wispmire Hollow is open to walk through. Keep it open, or close it until its fights exist?
- [ ] Is Cairnmoor next, or sounds, or more detail in one place you like?
- [ ] How does it run on your laptop? It was only tested without a real graphics card.
