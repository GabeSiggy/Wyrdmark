# The Salt Court: the layout

This is the plan of the city as it stands in the game: every room, its size, and what happens there. Gabriel signs it off, then ChatGPT makes the art for it. All sizes are in metres. A player is 1.8 m tall.

> Status: built with rough shapes, waiting for Gabriel's yes. The order and the shape of the run are Gabriel's (2026-12-26 and 2026-12-27: "massive", with the "ability to get lost"). The sizes are **[Guess]**.

**Who does what.** Claude owns the layout: where rooms are, how big, what blocks you, where you fight. ChatGPT owns how it looks. A finished piece goes into a slot by its name ([art-slots.md](art-slots.md)), and the code stays the same.

![The Undercity](layout/map-1-undercity.jpg)
![The Drowned City](layout/map-2-city.jpg)

## Rules

- **LY1 Tall houses.** GIVEN an alley, THEN the houses beside it are 4, 6 or 8 storeys of 3.6 m, so 14 to 29 m of wall, plus the roof. Under the plank ways they are lower, so part 3 can run over them.
- **LY2 Narrow alleys, then a court.** GIVEN the alleys, THEN they are 5.6 m wide and form a maze: few loops, so a wrong turn costs you something. Where several meet there is a court about 20 m wide. Enemies stand in every other court. The empty ones are for breath and for the townsfolk.
- **LY3 The Great Cistern.** GIVEN part 1, THEN its first big sight is a hall of 49 x 35 m and 15.8 m high. A causeway crosses it at the height of the upper drains, and its floor belongs to the lower ones, so you see where you will be later.
- **LY4 The smugglers' tunnel.** GIVEN the cave start, THEN a tunnel leads from the beach straight into the cistern (SC14).
- **LY5 Colossal things you never climb.** GIVEN any open place in the city, THEN at least one thing over 30 m tall stands in view: the sea arches, the two kings, the crown round the well, or the belfry. They also tell you where you are.
- **LY6 The size.** The sea wall is 312 m across on the inside.
- **LY7 Flat fights.** Every boss floor is flat, and nothing on it hides a ground warning.

## Heights

The beach is 0. Everything in the city lies below the sea outside.

| Height | What |
| --- | --- |
| +2 | Top of the sea wall |
| 0 | Wreckers' Cove. The sea outside is at -0.5 |
| -4 | Bell quarter, Bell Walk |
| -6 | Long Market, Fishmarket Steps. Dahan's roofs are at -6.5 |
| -8 | The Choir, Singers' Bridge |
| -10 | The king's island, round the well |
| -11.6 | The sea after the dam breaks |
| -14 | Streets, harbour, Toll Yard |
| -23.5 | Upper drains, the Great Sluice, the cistern's causeway |
| -32.5 | Lower drains, the cistern's floor, Morrigh's larder |

## Part 1: the Undercity

| Room | Size | What happens |
| --- | --- | --- |
| Drain from the beach | 5.5 wide, about 90 long | The first dark. Goes down 23.5 m, then straight on |
| Smugglers' tunnel | 5 wide, about 170 long | Cave start only. Rough rock, comes out on the cistern's floor |
| The Great Cistern | 49 x 35, 15.8 high | Causeway, pillars, a statue, a waterfall, a stair down. One pack on the causeway |
| Drains, both levels | 5.5 wide halls on a grid of 7 | The maze. Six packs. Dead ends have something in them (SC6, not built) |
| The long drain | 5.5 wide, 105 long | Straight under the sea wall to the sluice |
| **The Great Sluice, Senan** | 44 x 36, 18 high | Two halves, one wet and one dry. See [new-bosses.md](new-bosses.md) |
| **Morrigh's larder** | 26 x 26, 15.8 high | Hanging things, violet light |
| The King's Well | Shaft 30 across inside a 5.5 to 11 wide stair, about 30 deep | The way up to the city. Four packs on its landings |

## Part 2: the Drowned City

| Room | Size | What happens |
| --- | --- | --- |
| The sea wall | Walk 7 wide, 16 above the streets | The first view over the whole city. Three packs. Two gaps have fallen in |
| The Long Market | 36 x 42, between arches 9 high | The way in from the gate, with the two kings behind you. Two packs |
| Fishmarket Steps | 36 x 18, stair 11 wide | Down to the ring street. One pack |
| Ring street | 12 wide, 84 across in the middle | Links all quarters. Three packs. Your way back when you are lost |
| The alleys | 5.6 wide, four quarters | The maze (LY2) |
| Wall street | About 14 wide, all round | Outer way round the alleys, under the sea wall |
| **The Toll Yard, Oran** | 48 across, the fight in the middle 36 | Scales 16 high. Townsfolk stand here |
| **The harbour, Brannoc** | Quay 42 across, then a beach of 49 x 40 falling 2 m to an inlet | Wrecks he hauls up the beach, a tide, the great wreck in a gap in the sea wall (`brannoc.md`) |
| **The Choir, the Nine** | 46 across, 22 high | Round hall on a hill of its own |
| Singers' Bridge | 32 x 13, arches 7 high | The back way into the choir, from the wall stair |
| The drowned chapel | 22 x 20 | A side way up to the bells. One pack |
| The king's island | 52 across, crown pillars 34 high | Where you come up out of the well |

## Part 3: the dam breaks

| Room | Size | What happens |
| --- | --- | --- |
| West roofs | Planks 3 wide between roofs of about 10 x 9 | From the market to the island |
| East roofs | Planks 3 wide, three roofs of about 14 x 12 | From the market to the choir |
| **The Four Roofs, Dahan** | Four roofs of 20 x 14, planks of 9.2 between | Each roof can sink |
| **The bell court, Corran** | 40 across | The last dry place |
| Bell Walk | 18 x 42, pillars 13 high | Behind the court, up to the sea wall |
| The bell tower | 13 above the court, stair 4 wide outside, belfry 66 high | A climb for the view |

## How long the ways are

Measured by the test player: 24 ways, all of which can be walked without jumping. From the beach to Senan is 430 m, about a minute on foot without fights. From the lower drains up the well to the city is 218 m.

## Not decided yet

- What stands in the dead ends of the drains and alleys (SC6, SC28).
- Lamps that lead the main way through the alleys.

To draw the maps again after a change: `bash tools/salt_court_map.sh`.
