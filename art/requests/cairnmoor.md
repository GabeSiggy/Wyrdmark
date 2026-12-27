# Cairnmoor, the open moor

**Kind:** make, with a review of what stands there now. **Status:** open. Comes after Hawmoor, Saltgrave's cove and Wispmire's ferry.

Read `AGENTS.md`, `specs/hollow-courts/spec.md`, `specs/cairnmoor/spec.md` and `specs/environment-art/spec.md` (E25, E26) first. The code named here comes with pull request 58. Everything without **[Gabriel]** is Claude's guess, and you may improve it. The owner has decided the dark Celtic direction, and that no Viking shapes stay.

## What and why

- Cairnmoor is the open land between Hawmoor and the courts. Players roam it together: they defend a shepherd's hut, mark old waystones and sit out storms.
- It was grey boxes and a Viking boat. Claude has given it a first look with plain stand-ins.
- The player should feel: wide, windy and lonely, with something very old watching from the hill. It is the breather between dark dungeons, so by day it is the warmest place in the game. The squall takes that away in three seconds.
- Colours by day: heather purple, dry gold grass, grey stone, late sun. In the squall: slate blue, and only the vow marks and the fire keep their colour.
- **The landmark is the Vow Stone.** Two people swore a vow by holding hands through the hole in a stone. This one is 17 metres high, so ask who held hands through it. Players see it from everywhere on the moor.

The pictures in `art/requests/cairnmoor-reference/` show Claude's stand-ins. They show direction, not quality. The code is in `scripts/scenery/cairnmoor_scenery.gd` and `scripts/scenery/court_props.gd`.

## What the owner picked on December 26

**[Gabriel]** wants two of [your ideas](../visual-audit/concepts/places.jpg) mixed: the road with the standing stones, and the village pieces with woven fences and turf roofs. The moor should feel like the edge of a large town, with farms and countryside mixed in. So "lonely" from the list above now belongs to the far end, by the Vow Stone. Close to town there are fields, walls, animals' pens and smoke from chimneys.

## Order

1. **Your review** of the six pictures: what works, what looks cheap, what you would change.
2. **Three concept pictures**, 16:9, in `art/cairnmoor/`: from where players arrive, a farm with a fight beside it, and the view back to the edge of town. Send them as a proposal (`art/proposals/README.md`). Then stop. The owner picks before anything is modelled.
3. **The models**, in `assets/models/cairnmoor/`:

| File | What | Triangles, at most |
| --- | --- | --- |
| `vow_stone.glb` | The holed stone, 17 m high, with a ring of vow marks | 40,000 |
| `shieling.glb` and `shieling_burnt.glb` | The shepherd's hut, whole and burnt. Same walls, so one can replace the other in the same spot | 30,000 each |
| `farmhouse.glb`, `field_wall.glb` (4 m piece), `wattle_fence.glb` (3 m piece), `animal_pen.glb` | The farms at the edge of town | 30,000 for the house, 4,000 for each other |
| `cairn.glb` | A waystone of stacked field stones. Its light is a separate part, because it changes colour when it is marked | 12,000 |
| `wrecker_boat.glb` | The wreckers' round hide boat, pulled up on the cliff edge | 12,000 |

One unit is 1 metre, the origin is on the ground in the middle, and the front faces +Z.

## Must keep

- Places and sizes. Enemies fight around all of these, and players bump into the same boxes as now.
- The ring of white stones around each waystone. It shows how far its shelter reaches in a squall.
- The hut's antlers may go, but no carved dragon heads or crossed gable boards.
- Letters are the vow marks (`data/vow_marks.json`), never Norse letters.
