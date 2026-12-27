# Request: the art for the big drowned city

**Kind:** make (models and textures). Paintings first are welcome. **Status:** open since December 27, when the owner said yes to the layout. It comes after [the two entrances](hawmoor-entrances.md).

**Keep files small.** The copy for friends is 518 MB, and the limit is 524 MB. Use the shared scans in `assets/scans` and `assets/pbr` first, run `python3 tools/share_scans.py` last, and write the size of your new files in the pull request.

The city is now 312 m across and can be walked from end to end. The layout and the fights are ours, and they stay as they are while you work. How it looks is yours. Everything you see in the pictures is a rough stand-in.

**Read first:**

1. `specs/salt-court/layout.md`: every room, its size, its height and what happens there, with two maps.
2. `specs/salt-court/art-slots.md`: the name, size and rules of every piece. A file with the right name in `assets/salt_court/props/` appears in the game by itself.

Pictures of the places as they are now are in `salt-court-city-reference/`. Start with these:

![The whole city](salt-court-city-reference/overview.jpg)
![Map of the city](salt-court-city-reference/map-2-city.jpg)

## The pieces, in the order that changes the city most

| # | Slots | Why first |
| --- | --- | --- |
| 1 | `tenement_4`, `tenement_6`, `tenement_8` | About 200 houses. They are the city |
| 2 | `sea_pier`, `sea_pier_broken`, `sea_arch` | On the skyline from nearly everywhere |
| 3 | `colossus`, `belfry`, `crown_pillar`, `crown_pillar_broken` | The four landmarks people find their way by |
| 4 | `yard_ship`, `yard_piece_1` to `yard_piece_3`, `great_ship` and `yard_crane` (see [brannoc-shipyard.md](brannoc-shipyard.md)), then the boss room props already in the list | The rooms where you stand still and look |

No slot exists yet for the street floor, the sea wall, the market arches, the drains, lamps and stairs. They are built from the shared photo textures. If you want to replace one, tell us which, and we make a slot with a size.

## What must stay true

- Massive and overwhelming, but a player is 1.8 m tall. Give doors, steps and railings their real size, so the big things look big.
- Alleys are 5.6 m wide and people fight in them. Below 4 m, nothing sticks out more than 0.2 m from a house.
- Boss floors stay flat and calm. Red ground warnings must be readable on them.
- The light: blue lamps are the way on, violet lamps are side rooms. Don't use those two colours for anything else that glows in the streets.
- The skies stay. The owner loves them.
- Dark Celtic and drowned: round towers, coral, weed, barnacles, bells. Nothing Viking, no longships, no Norse letters.
- Weight: at most 15,000 triangles for a house, 60,000 for a colossal piece. The city is already at 3 to 7 million triangles a picture. Run `tools/share_scans.py` on every file.

## Please tell us

- Which room looks too empty or too small for its painting.
- A size that makes a worse picture. We can still move it before the owner signs off.
