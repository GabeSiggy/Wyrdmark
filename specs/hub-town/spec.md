# Hub town spec: Hawmoor

> The town was called Runewick until Dec 26, 2026. File names and ids still say so. Its look and names: `specs/hollow-courts/spec.md`.

Built, 2026-12-20 (tasks HT1 to HT7 done). \[Guess\] marks a call made without Gabriel. Numbers live in `data/hub/runewick.tres`, not in this file.

## Overview

**Hawmoor** is the harbour town where every session starts and every run ends. Friends meet there, gear up, test their damage, check the weekly goals and step through a portal into a dungeon. It follows the vision's session loop: "gather in the hub town, pick a dungeon, run it, split the loot, spend it, log off" (`docs/vision.md`).

The name comes from *haw*, the red berry of the hawthorn, because the town grew around the Oathtree. It is not themed on any one dungeon (naming rule in `CLAUDE.md`). Gabriel picked it.

**Look.** A small Celtic harbour at dusk: a stone quay and wooden jetties, two moored round-bellied boats, round thatched houses, the Oathtree on the green, a stone circle where the dungeon portals stand. Simple shapes and a few lamps that cast no shadows, so the weak laptop runs it (budget and full look: `specs/environment-art/spec.md`, E2 and E10).

**Inspired by:** Fellowship's Stronghold (a hub you form up in before a dungeon), AQW's Battleon and Wizard101's Ravenwood commons (a town where everyone hangs out and shows off), WoW's target dummies with a damage meter, and WoW Retail's weekly vault board.

**In scope:** the town layout, arrival and return, dungeon portals, two vendors, the enchanting workshop (salvage, learn, enchant), a dummy yard with a meter board, the weekly goals board, three spawn points for friends.

**Out of scope:** the networking itself (the co-op thread owns it), weekly goal rules and gear equipping (the weekly goals and gear thread owns them), swearing and breaking vows (gearing spec T6 and T7), housing, a bank, a mailbox, chat.

## Town layout

Players arrive on the **quay** facing north, into the square.

| Place | Where | What it does |
| --- | --- | --- |
| The Quay (arrival) | South | Three spawn points for up to 3 friends. Two round-bellied boats moored. |
| Oathtree Green | Centre | The Oathtree, a giant hawthorn, with a sign naming every place. Rest here. |
| The Crossings [Guess: the name] | North | One entrance for each dungeon, built as a place of its own: Saltgrave's drowned bell at the end of the street, Wispmire's last ferry on a black pond to its right, and the portal to Cairnmoor on the left. |
| Market Row | East | Two vendor stalls: the material merchant and the recipe seller. |
| Enchanter's Workshop | West | The enchanting bench (salvage, learn and enchant). |
| Dummy Yard | North-west | Training dummies and the meter board. |
| Class Stones | North-east of the square | Switch your character's class, for testing (character-select CH9). |
| Weekly Board | Square, beside the Oathtree | This week's goals and the weekly cache. |

The Training Yard stays as a separate practice scene (tide pool, sparring partner). A portal west of the street leads to it, and it gets a portal back to Hawmoor.

## Requirements

### Arrival and moving around

- **H1 Start in town.** GIVEN a character was picked or made (character-select CH2), WHEN Hawmoor loads, THEN the player stands on the quay in Hawmoor with the HUD and a short welcome line naming the places.
- **H2 Return home.** GIVEN a player uses a dungeon's exit portal or the Training Yard's town portal, WHEN it loads, THEN they arrive on the quay in Hawmoor.
- **H3 Safe town.** GIVEN a player is in Hawmoor, WHEN anything runs, THEN no enemy can hurt them; only the dummies can be attacked, and Rest (C) works as anywhere else.
- **H4 Spawn points.** GIVEN 1 to 3 players arrive together, WHEN they spawn, THEN each gets their own spawn point on the quay, so nobody spawns inside another player. The co-op work places remote players with the same list.

### Dungeon portals

- **H5 Entrances.** GIVEN a player stands at an entrance or portal, WHEN they press E, THEN it loads that place: the Salt Court, the old Saltgrave Barrow at the chosen difficulty, Wispmire Hollow, Cairnmoor or the Training Yard.
- **H30 The city first.** GIVEN Hawmoor, THEN the bell at the end of the street leads to "The Salt Court: the drowned city". The old, straight Saltgrave is a plain portal off to the side, is called "Old Saltgrave Barrow" everywhere, and tells you on arrival where the city is. (Gabriel, 2026-12-27: a playtest ended up in the old dungeon by accident. The old one stays until the city has loot and Marks: [Guess])
- **H6 Closed portal.** GIVEN a dungeon whose scene doesn't exist yet, WHEN a player presses E at its portal, THEN nothing loads and the prompt says it is not open yet.
- **H7 Leader picks.** GIVEN a party of 2 or 3, WHEN anyone presses E at a dungeon portal, THEN only the leader's choice takes the party in (D1 in the Saltgrave spec). Until co-op lands, the solo player is the leader. \[Guess\]

### Entrances that show the danger

Gabriel picked these two on December 26 (`art/proposals/picks.md`, picks 3 and 4): the drowned bell for Saltgrave (now the Salt Court, H30), and the last ferry, with no portal, for Wispmire. A harder run has to show on the entrance.

- **H26 One entrance for each dungeon.** GIVEN Hawmoor, THEN the Salt Court's entrance is wet steps that lead down under a cracked bronze bell. Wispmire's is a boardwalk to an empty boat with a lantern. Neither has a swirl of light. Players can't fall down the steps or into the pond.
- **H27 Pick the difficulty there.** GIVEN the Mark Stone beside the old Saltgrave Barrow's portal, WHEN the player presses E, THEN the choice goes from Normal to Mark 1, up to the highest unlocked Mark, and back to Normal. The portal's name says which one is chosen, and going in starts that one. The choice is saved. Normal keeps the last Mark for the red portals in the yard and on the moor. Picking never starts a run (ChatGPT's notes, `art/hawmoor-difficulty`).
- **H28 The entrance looks as hard as it is.** GIVEN a chosen difficulty, THEN the entrance has one of four looks: Normal, Mark 1 to 3, Mark 4 to 6, Mark 7 to 10 (data, [Guess]). Each look adds to the one before. Shape and movement change, not only colour, so colour-blind players see it too. The bell and the ferry both have these looks, but stay on Normal until the Salt Court and Wispmire have Marks. Then the Mark Stone moves to the bell.
- **H29 The party sees the same.** GIVEN a party in town, WHEN the leader changes the difficulty, THEN the portal's name changes for every friend too, also for a friend who arrives later. A friend who presses E at the stone is told that the leader picks.

- **H31 Finished entrances drop in.** GIVEN `gate_saltgrave.glb` or `gate_wispmire.glb` in `assets/models/hawmoor`, THEN the game shows it in place of the stand-in, with its own moving parts, lights and harder looks. Without the file the stand-in stays. A harder look without a file adds nothing. The hole in the ground, the pond, the boardwalk and the walls come from `data/hub/gates`, so a new size needs no code. File and part names: `art/requests/hawmoor-entrances.md`.

### Vendors and gold

- **H8 Gold.** GIVEN a player, WHEN the game saves, THEN their gold is saved with the rest of their progress. A new character starts with 0 gold.
- **H9 Sell.** GIVEN a vendor's window is open, WHEN the player sells a gear piece or recipe from their bag, THEN it leaves the bag and they gain gold by its rarity (data). Gear with vows or an enchant asks to confirm first, like salvage (gearing R5.2).
- **H10 Buy.** GIVEN a vendor's window is open, WHEN the player buys an item they can afford and have room for, THEN the gold is spent and the item goes into the bag. If they can't afford it, or the bag is full, nothing changes and a line says why.
- **H11 Material merchant.** GIVEN the material merchant, WHEN their window opens, THEN they sell Oathbreaker's Salt and Vow Dust for gold (vision decision: the salt drops from bosses and sells at a material merchant).
- **H12 Recipe seller.** GIVEN the recipe seller, WHEN their window opens, THEN they sell the vendor enchant recipes (the Tidebound set recipes, gearing spec "Enchant recipe sources": vendor, baseline power).

### Townsfolk

- **H22 People, not dolls.** GIVEN Hawmoor, WHEN a player looks at the two stalls and the Enchanter's Workshop, THEN a person with a human body, real materials and hanging clothes stands at each: Muirne (metal and vow dust), Cathal (recipes) and Goban (the workshop smith). They breathe, shift their weight and look around. Up close their faces hold up too: skin with pores and wrinkles, shadowed eyes with lashes, soft hair, and no face the same left and right. From the game camera, brow, eye sockets, cheekbones and jaw still read. Their clothes show their work: soot, stains and a muddy hem. Each wears a hawthorn sprig, the token of the town, and one small dull vow mark: Muirne on the back of her hand, Cathal at the wrist, Goban burnt into the apron. No fur, paired brooches, plaited beards or Norse letters. Names and characters are \[Guess\].
- **H23 They notice you.** GIVEN one of them, WHEN a player opens their window, THEN they greet them with a nod and a gesture.
- **H24 Nobody stands like a statue.** GIVEN one of them, WHEN nobody talks to them, THEN their weight goes from one leg to the other, and every 9 to 18 seconds they do something of their own: Muirne weighs dust in her palm or leans in to look over the square, Cathal turns a page or strokes his beard, Goban checks the head of his hammer or wipes his brow. Their feet stay put. WHEN a player is within 6.5 metres, THEN their head follows that player.
- **H25 Light enough.** GIVEN one of them, THEN the model has at most 300,000 triangles up close and gets simpler by itself further away.

### Enchanter's Workshop (enchanting)

The workshop is the station the gearing spec's salvage and enchant rules (R5, R6) need. Swearing and breaking vows come later.

- **H13 Salvage.** GIVEN a gear piece in the bag, WHEN the player salvages it at the workshop and confirms, THEN it is destroyed and they get materials by its rarity from the gearing spec's yield table (R5.1). A piece with vows or an enchant needs a second confirm (R5.2). WHEN the bag has no room for the materials, THEN nothing is salvaged and the window says so, so materials are never lost.
- **H14 Learn.** GIVEN a recipe item in the bag, WHEN the player learns it at the workshop, THEN it moves into their enchant book for good and the item is used up (R6.1). A recipe already known says so and stays in the bag (sell it instead).
- **H15 Enchant.** GIVEN a known recipe and a gear piece, worn or in the bag, whose slot matches, WHEN the player has the materials and confirms, THEN the materials are spent and the piece gets that enchant (R6.2). A piece that already has one asks to replace it (R6.3).
- **H16 Enchant book.** GIVEN the workshop window, WHEN it opens, THEN it lists every known recipe with its slot, effect and cost, and greys out the ones the player can't pay for.

### Dummy Yard and meter

- **H17 Dummies.** GIVEN the Dummy Yard, WHEN a player attacks, THEN there is one lone dummy and a pack of three close together (for cleave and chains). Dummies never die and never hit back.
- **H18 Live meter board.** GIVEN a player is hitting the dummies, WHEN the board updates, THEN it shows their damage, DPS, healing and fight time, live, in big text over the yard.
- **H19 Fight results.** GIVEN a player stops attacking for the out-of-combat time, WHEN the fight ends, THEN the board keeps its result (class, DPS, time, gear level) in a short list of recent fights.
- **H20 Timed trial.** GIVEN a player presses E at the board, WHEN they next hit a dummy, THEN a fixed-length trial (data, \[Guess: 60s\]) starts; when it ends the board shows the trial DPS and the player's best trial for that class and gear level, which is saved.

### Weekly board

- **H21 Weekly goals.** GIVEN the Weekly Board, WHEN a player presses E, THEN a window shows this week's goals with progress, rewards and done marks, and the weekly cache, using the weekly goals system (`Game.weekly`). With no cache to open, it says how to get one.

## Design (Godot)

- **Scene:** `scenes/runewick.tscn` with `scripts/levels/runewick.gd`, built in code like the other levels with `Greybox`. The character select screen is the project's main scene and leads here. `spawn_points` is an `Array[Vector3]` and `_spawn_local_player()` is the one place the local player is created, so the co-op work can hook in.
- **Data:** `data/hub/runewick.tres` (`HubData`): vendor stock and prices, sell prices by rarity, salvage yields by rarity, enchant recipes (slot, effect, cost), trial length, recent fights kept.
- **Pure logic, unit tested (no scene nodes):** `Shop` (buy and sell against the bag and gold), `Workshop` (salvage, learn, enchant), `MeterBoard` (fight and trial tracking from damage events and the clock).
- **Scene pieces:** `HubStation` (an `Interactable` that opens a window), `HubWindow` (a CanvasLayer with buttons; Esc or walking away closes it), `MeterBoardSign` (the 3D board).
- **Entrances:** `DungeonGate` (a `HubPortal`) puts up the model and shows the look. `GateArt` loads the finished `gate_*.glb` files (H31). `GateProps` draws the plain stand-ins until they arrive. `GateSizes` (`data/hub/gates/*.tres`) holds what the town keeps clear and what stops you. `MarkLadder.gate_look()` turns a Mark into a look. `Net.send_picked_mark()` tells the party.
- **Game:** `Game.gold`, saved; `Game.RUNEWICK` and `Game.go_to_hub()`; `Game.known_recipes` reuses `won_recipes`. The dungeon exit portal and the Training Yard return to Hawmoor.

## Tasks

1. **HT1** Hawmoor scene, layout, spawn points, main scene, return portals. (H1 to H4)
2. **HT2** Portals, open and closed. (H5 to H7) HT9 replaced the Portal Circle.
3. **HT3** Gold, `Shop` logic and the two vendors with their windows. (H8 to H12)
4. **HT4** `Workshop` logic and the Enchanter's Workshop window. (H13 to H16)
5. **HT5** Dummy Yard, `MeterBoard` logic and the board. (H17 to H20)
6. **HT6** Weekly Board window reading `Game.weekly`. (H21)
7. **HT7** `--autotest=hub` walks the town, uses each station and takes screenshots.
8. **HT8** Models of the townsfolk: `tools/blender/npcs.py` (bodies and clothes), `tools/blender/npc_moves.py` (movement), `NpcModel`. (H22 to H25)
9. **HT9** The Crossings: both entrances in four looks, the Mark Stone with Normal, and the party sees it. (H5, H26 to H29) *Built with plain stand-ins.*
10. **HT10** The finished entrance models load by themselves, and their sizes are data. (H31)

## Open questions

- [x] What is the town called? Hawmoor (Gabriel, 2026-12-26).
- [ ] Gold comes only from selling to vendors for now. Should bosses drop gold too?
- [x] Enchants change combat numbers since 2026-12-26 (gearing spec R20).
- [x] Should the Training Yard's class stones move into Hawmoor? Yes (Gabriel, 2026-12-25).

## H32 • Roads from Hawmoor
The owner moved the Salt Court approach west. This supersedes the north-street location in H30. Walk west past the workshop, through the opening and along a winding pass to the single Drowned Bell. The sleeping whale should be visible from the gateway. Keep the last three metres of stair approach open. The ferry uses the eastern jetty at the south quay (H33). Cairnmoor and the legacy Barrow retain their destinations. Preserve the existing travel prompts and difficulty rules. Check routes at eye level and sweep the path against collision.

## H33 • Last Ferry on the quay
Replace the eastern jetty with the ferry boards. Approach from the town facing south. Keep the harbor dry and working, with vegetation on the ferry and the marsh across open water. Amber lights drift and flicker among the distant trees. Close the old pond. Test walking from the quay to interaction range and block the sides.

## H34 • West sightline
Keep the western path and Bell functional. Frame a much larger sleeping island farther out at sea. Frame the whale to the left of a tall snapped mast. A separate broadside with exposed ribs rises toward the Bell on the right. Both fragments should move against the distant silhouette during the approach. Scenery only, no collision, lamp, sky, or gameplay changes. Verify the reveal, both hub gates and scenery limits.
