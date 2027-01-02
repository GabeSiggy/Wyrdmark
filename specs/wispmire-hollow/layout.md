# Wispmire Hollow, the swamp

> 2027-01-02. **[Owner]** "I'm thinking we fix up the Marsh Dungeon to be at the level of the other two?"
>
> **[Owner]** "I don't want a direct copy / paste.. is the layout of glassmere the same map overlay as the city??" The first version of this page had Glassmere's plan: four bosses in a ring, any three open the middle. It is gone.
>
> **[Owner]** "I kind of want the marsh to be shallow water with trees and roots and the Fog blocking far vision, but add marsh style tree's and foliage. And let's have hidden alligators or fish etc that you don't see until they are basically already attacking you. Scary jump scares from mobs etc"

> **[Owner]** On the swamp: "I like the approach to it yes! There still needs to be regular enemies on top of the jump scare ones."

The owner's words decide the swamp, the trees, the fog and the things that hide. How each of them works is a **[Guess]** until the owner has walked it. The dungeon you reach from Hawmoor is unchanged: this is a rough version beside it.

![The map](layout/map.jpg)

## The idea: it's all water, and something is in it

There are no paths. You wade through knee-deep black water, anywhere you like. Walls of roots stand in it, with gaps between them. You see 19 m. Past that there is only fog.

![In the swamp](layout/swamp.jpg)

![Walls of roots](layout/roots.jpg)

The swamp has no centre and no ring. It sprawls from the ferry in the south-west to the queen's hill in the far north-east, with four bosses at its edges. What makes each dungeon's map its own:

| | The Salt Court | Glassmere | Wispmire |
| --- | --- | --- | --- |
| You walk | Streets, on three levels | Forest trails | Anywhere, through water |
| You find your way by | Towers and the harbour | The forest in the sky | The lamps you light yourself |
| What you fear | The dam | Time stopping | The water you stand in |
| The end | The dam breaks | The lake opens | The hill is open from the start, if you dare |

## What hides

| | Where it comes from | What it does | Then |
| --- | --- | --- | --- |
| **Mudjaw**, an alligator 4.5 m long | Under the water, 6 m away | Lunges, bites, and holds you for 1 second | Fights on, slow and strong |
| **Blackpike**, a pike as long as a man | Under the water, 7 m away | Leaps through the air at you | After 3.5 seconds it goes under, and comes again from another side |
| **Sunken Thrall**, a bog body | Right behind you | Stands up and grabs you | Fights on like a Peat Thrall |

![A Mudjaw](layout/mudjaw.jpg)

![A Blackpike](layout/blackpike.jpg)

There are 38 of them, and at the Hags three rise together. Pale lights float over every third one, to draw you in. Logs lie in the water that look like a Mudjaw's back. The ferry, the Fairy Ring, Heron Stand and the Crannog are safe.

**Fair, but only just.** Bubbles come up less than half a second before it jumps. A fast dash can still save you.

## What you can see coming

Ordinary enemies stand and wade everywhere too. You see them as shapes in the fog first. What lives where:

| Side | Who |
| --- | --- |
| The wisps' side, south-west | Peat Thralls, wisps and wisp swarms |
| The king's side, north-west | Turf-Cutters, thralls and a Keener |
| The drowned side, south-east | Drowned Rowers and Keeners |
| The hill | Courtiers, Thornknights and Changelings |

There are 27 groups of two or three. Five bands walk from place to place and back: the Lamp-Takers, the Peat King's Men, the Washer's Women, the Hollow Hunt, and the Queen's Watch round the hill. They mix badly with what hides: a fight near a hidden one wakes it.

![Shapes in the fog](layout/wanderers.jpg)

## The queen

Her hill stands open from the start. But every boss still alive has a vow that holds her up: each gives her 20% more health. So you can go straight to her, or break the vows first, in any order.

![The hill](layout/hill.jpg)

## The lamps

Dead lamps stand all over the swamp. Light one and it burns for the rest of the run: it clears the fog round it, a shaft of light stands over the trees where it is, and you wake up there after a death. Climb the Leaning Tower to see them all from above the fog.

![From the tower](layout/tower.jpg)

## Try it

- **On Windows:** run `Walk the Marsh.cmd`, pick a class and where to begin.
- **Without the script:** `godot --path . res://prototypes/wispmire/marsh.tscn -- --autotest=marsh --first-person --class=barrow_knight`. Add `--at=ring` to begin beside Old Lanthorn, `--at=king` for Fiachra, `--at=gallop` for Dorcha, `--at=tower`, or `--at=hill` at the queen's door.
- **Use:** the interact key lights a lamp.

## Who it helps

You stand in water nearly everywhere, so you and your enemies are Soaked and Grounded. Lightning hits harder but doesn't jump. The bosses' stone floors are the exception. Fog favours close fighters. Burning goes out.

## Rules

- **OM1 Wade anywhere.** GIVEN the ferry, THEN you can wade to every place and to all four doors of the hill, and no boss stands in the way of anything.
- **OM2 Fog.** You see 19 m. Lamps, and the places where bosses die, hold it back.
- **OM3 Roots are walls.** Tangles of roots and trees are solid. Everything else that grows there is not.
- **OM4 The next lamp is never far.** No spot in the swamp is more than 75 m from a lamp.
- **OM5 Quiet places.** Nothing hides within 14 m of the ferry, the Fairy Ring, Heron Stand or the Crannog.
- **OM6 Lamps.** WHEN you light a dead lamp, THEN it holds the fog back, is seen from anywhere, and is where you wake up after a death. Whoever you were fighting waits again. A boss's great lamp lights only when that boss falls.
- **OM7** is gone. It was the bog that swallowed you off the path. There are no paths now.
- **OM8 The queen's vows.** She can be fought from the start. Each living boss gives her 20% more health.
- **OM9 Ordinary enemies.** Groups and bands are on every side of the swamp, in water you can reach. None stands within 16 m of a quiet place.
- **AM1 Hidden.** GIVEN something hides, THEN you can't see, target or hurt it. It waits until you are 3.4 m away, or until you are within reach and about to walk past.
- **AM2 Bubbles.** WHEN it attacks, THEN bubbles and a ring show for 0.35 to 0.45 seconds.
- **AM3 The jump.** THEN it comes out with spray, a scream and an open mouth.
- **AM4 One bite.** It bites once on the way. Step aside in time and it misses.
- **AM5 Again.** A Blackpike goes under after 3.5 seconds and comes again from another side.
- **AM6 It waits.** WHEN it loses you, THEN it goes back under, where it waited before.

Numbers: `prototypes/wispmire/marsh_numbers.tres`, and the Ambush part of `mudjaw.tres`, `blackpike.tres` and `bog_riser.tres` in `data/enemies/`. OM1, OM4, OM5 and OM9 are checked each time the map is drawn (`python3 tools/wispmire_map.py`). The game checks the rest: `bash tests/check.sh marsh`.

## Walked through in five sections

Owner, 2027-01-02: look at the dungeon in sections, find two things wrong in each, fix them. Done from eye height in every place. The fixes are all [Guess].

| Section | What was wrong | What it is now |
| --- | --- | --- |
| South-west: ferry, Lanthorn | The landing was a bare lawn that told you nothing | Left-behind boats, one bitten in half, bones and a drag mark up from the water |
| | Lanthorn's pool pulled you in but could not be seen, and his four safe stones looked like the others | The pool is real water, those stones carry a lantern, and his wisps sit in wattle pens |
| North-west: king, offerings, names | The King's Pool was a dark patch on a field | A dug pool with bog oak posts, torcs, skulls and stacks of cut peat |
| | The Offering Stones and the Names had nothing to look at | A heap of gifts with hands reaching for it, grave mounds with candles, one grave open |
| Middle: tower, Fairy Ring, Crannog | The Leaning Tower stood straight | It leans five degrees, stair and all, with two lit posts at its foot |
| | The fairy tree glowed like a lamp, and the village on posts stood on dry mud | Dusky blossom, and a floor of planks over the water |
| South-east: Hags, Lines, Ford, Weir | You could walk through the big peat islands | They are solid, and no tangle grows into them |
| | Shrouds looked like folded paper, and the Ford and the Weir were empty water | Torn wet cloth, a crossing with a washing stone and red water, woven fences and a rack of eels |
| North-east: Gallop, Elk, hill | The hill's green shell stuck through the passage walls | Thicker walls, a wider cut |
| | Standing stones and the elk's bones were glaring white, and the Gallop was empty | Dark mossy stone, peat-brown bone with spears in it, and lost carts round the edge |

## What is rough or missing

- The Washer is not built. A stolen light waits in her room. Take it and it counts as that boss beaten.
- The hidden boss, loot, and a way in from Hawmoor are not in this version.
- One player only.
- Trees, roots, the Mudjaw and the Blackpike are made by script. ChatGPT can replace them: `prototypes/wispmire/swamp_kit.gd` and `scripts/models/swamp_beast_model.gd`.
- **Not checked:** whether the scares scare, whether there are too many enemies, whether the dark is right on a real screen, and the frame rate on a real graphics card.

## Next steps

1. The owner walks it and says what is wrong.
2. Build the Washer.
3. Small sounds and false alarms: frogs that fall silent, herons that fly up, bubbles with nothing under them.
4. Put it behind the portal in Hawmoor in place of the corridor, with loot and up to five players.
