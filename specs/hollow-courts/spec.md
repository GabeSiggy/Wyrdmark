# Feature spec: The Hollow Courts (the game's identity)

Dec 26, 2026. Gabriel picked this direction, "runes become vows", and the town name Hawmoor on Dec 26. **[Guess]** marks a call made without Gabriel.

## Overview

Testers said Wyrdmark feels a lot like Valheim. The cause is the look and the words: longships, round shields, Viking helmets, Norse letters and the word "rune". This spec replaces those with a world of our own, a dark Celtic fairy tale. **The rules of the game don't change.** Damage, odds, builds, bosses and saves work as before.

**In scope:** the story frame, the new words and names, the new letters, and what each place and group of enemies should look like.

**Out of scope:** new mechanics, new dungeons, balance, and the skies and layouts Gabriel already likes.

## The world in five lines [Guess: the details]

1. Fairy courts live under the hills. They give power to anyone who swears a vow, and every vow has a price.
2. A **wyrdmark** is the mark a bargain leaves on you. That is why the game keeps its name.
3. When a ruler breaks a vow, the whole court goes hollow: its people can't live and can't die. Each dungeon is one hollow court.
4. The three classes are people who paid. The Barrow Knight gave up their death, the Ogham Seer their face, the Stormcaller their legs.
5. **Hawmoor** is the truce town. No court may break a vow inside it. It grew around the **Oathtree**, a huge old hawthorn ("haw" is its red berry).

Each court may borrow from a different Celtic culture: Irish, Breton, Welsh, Scottish [Guess].

## Words used here

- **Shown name**: the text a player reads.
- **Saved name**: the text the game writes in a save file, or uses inside the code. Items are saved by name, so changing one would lose people's items.

## New words

| Today | New shown word |
| --- | --- |
| Rune | Vow |
| Carve a rune | Swear a vow |
| Rune stone: Fire | Vow stone: Fire [Guess] |
| Fuse two runes, a fusion | Strike a bargain, a bargain |
| Unknown fusion "???" | Unspoken bargain, still shown as "???" |
| Polish (wipe the runes) | Break the vow |
| Polishing Grit | Oathbreaker's Salt [Guess] |
| Rune Slate | The Tally, a notched stick [Guess] |
| Carving bench | Oath bench [Guess] |
| Rune Dust | Vow Dust [Guess] |
| Recipe book | Unchanged |

Triad, Weave, Wyrd, Marks 1 to 10, all stats and all bargain names (such as Phoenix) stay. "Mark" already means difficulty, so never use it alone for a vow. Ogham, the old Irish tree alphabet, stays for the Seer and Wispmire: it is Celtic and it is not a rune.

## New names [Guess, except Hawmoor]

| Today | New shown name |
| --- | --- |
| Runewick | **Hawmoor** (picked by Gabriel) |
| Rune Square | Oathtree Green |
| Hrafnkel the Unwritten, Barrow King | Corran the Unsworn, Barrow King |
| Morrigh the Rune-Eater | Morrigh the Vow-Eater |
| Brannoc the Wreck-Warden | Unchanged |
| Hunt Rune, Name Rune | Hunt's Vow, Broken Vow |
| Bindrune Seal | Binding Oath |
| Hrafnkel's Runestone | Corran's Oathstone |
| Drowned Huscarl, Huscarl Chop | Drowned Bell-Warden, Bell Toll |
| Huscarl Shield-Bearer | Drowned Gate-Warden |
| Phase 3: carve his name, Unwriting, NAMED | Mend his vow, the Unswearing, OATHBOUND |
| Feat: Written in Time | Sworn in Time |
| Rune-Hex, Unwritten Blade | Vow-Hex, Unsworn Blade |
| Unwritten Causeway, Tomb of the Unwritten King | Unsworn Causeway, Tomb of the Unsworn King |
| Morrigh's Carving Room | Morrigh's Vow Larder |
| The Drowned Longship, Raiders' War Camp | The Drowned Ship, Wreckers' Camp |
| Carver's Workshop | Enchanter's Workshop |
| Ebbwalker Raider | Ebbwalker Wrecker |
| Ebbwalker Raid Captain | Ebbwalker Reeve (a town official) |
| Runeward Sentinel, Rune Sunder | Oathward Sentinel, Oath Sunder |
| Runeburst (weekly affix) | Vowburst |
| Drowned Jarl's Helm | Drowned Lord's Helm |
| Unwritten Staff, Crown of the Unwritten | Unsworn Staff, Crown of the Unsworn |
| Rune-Gnawed Mantle, Rune-Eater's Hunger | Vow-Gnawed Mantle, Vow-Eater's Hunger |
| Townsfolk Ragna and Brokk (not in the game yet) | Muirne and Goban |
| Drowned Rower (Wispmire) | Drowned Ferryman |

Other names follow the same pattern: Vowburst, Vow Circlet, Vow-Eater Violet. The Waystones of Cairnmoor are still "carved", because that is about cutting stone.

## The letters: vow marks

![Twelve vow marks](vow-marks.png)

Every mark is a stem with a **crown** (moon, open ring, spiral or antler), one to three **tally notches**, and a foot. There is one for each of the ten vows and two spare. The shapes are in `data/vow_marks.json`, so the game and the Blender scripts can draw the same ones. The shapes are [Guess].

They are original. Don't add real Norse runes. Some of those are also used today as hate symbols, so a new mark must not look like one.

## Look of each place

| Place | Goes | Comes instead | One big landmark |
| --- | --- | --- | --- |
| Hawmoor | Longships, longhouses, round shields, dragon heads, striped sails, rune stones | Crooked round houses held by roots, doors of light in the hills, woven awnings, posts hung with ribbons and tokens, small round-hulled boats | The Oathtree |
| Training yard | Shields, banner poles | Straw figures, oath posts | None yet. The wicker giant [Guess] stands beside the dummy yard in Hawmoor |
| Saltgrave, the Salt Court | Longship wrecks, Norse carvings | A drowned city: round towers, court arches, coral, barnacles, weed | A fallen bronze bell |
| Cairnmoor | The striped longboat, plain grey boxes | Heather, field-stone waystones, a turf-roofed hut, a hollow hill, a round hide boat | The Vow Stone: a giant slab with a hole, where two people swore a vow hand in hand through it [Guess] |
| Wispmire | The drowned longship | A ferry landing | The queen's mound, as today |

**People and enemies**

- Saltgrave's dead are the city's own watch and dock workers. Skin is blue-purple and swollen, with coral, barnacles and weed. Gear is green bronze, shell and rope.
- The Barrow Wight is dry: bone, cracked skin and raven feathers, never sea growth.
- Townsfolk wear woven wool and one small, dull vow mark. No fur collars, paired brooches or plaited beards.
- Classes keep their outlines. Only Norse ornament goes.

## Requirements

- **HC1 No old words on screen.** GIVEN any text the player can read, THEN it has no "rune", "Runewick", "Norse", "jarl", "huscarl" or "raider".
- **HC2 One word per thing.** GIVEN the tables above, WHEN a screen, tooltip or message names one of those things, THEN it uses the new word.
- **HC3 Old saves keep everything.** GIVEN a save made before the change, WHEN it loads, THEN every item, vow, bargain, recipe, material and appearance is still there and shows its new name.
- **HC4 Saved names don't change.** GIVEN the rename, THEN saved names, ids, file names and build codes stay as they are. Old build codes load the same build (B11).
- **HC5 Same rules.** GIVEN the same gear, abilities and boss, THEN every number is the same before and after.
- **HC6 New letters only.** GIVEN any carved or glowing letter in a place, on a model or in the interface, THEN it is a vow mark or Ogham.
- **HC7 One source for shapes.** GIVEN the vow marks, THEN the game and the Blender scripts read them from one data file.
- **HC8 No Viking shapes.** GIVEN any place, person or item, THEN it has no longship, dragon-head prow, round shield, Viking helmet or fur-and-brooch costume.
- **HC9 One landmark per place.** GIVEN a player arriving in a place, THEN its landmark from the table above can be seen, and it doesn't block fighting space.
- **HC10 Keep what works.** GIVEN the new look, THEN skies, layouts, routes and class outlines stay.
- **HC11 New content fits.** GIVEN a new dungeon, THEN its spec says which court it is, who ruled it, which vow was broken and which culture it borrows from.

**Class identity rules touched:** I10 (the Slate's shown name) and I11 (names of chase items). No class gains or loses anything.

## Design

- **One list of names.** `data/names.tres` maps each saved name to its shown name. One small script, `scripts/core/shown_names.gd` (`ShownNames`), looks a name up and returns it unchanged if it isn't listed. Screens ask it before they show an item, material or enchant (HC3, HC4).
- Enemy, boss and zone names are already display text in data files, so those change in place.
- Fixed sentences in scripts change in place.
- Friends playing together must run the same version (the co-op version went up by one). Names of loot sent between players stay the saved ones, so nothing else changes in co-op.
- Shapes: `scripts/scenery/court_props.gd` (`CourtProps`) holds the new props: Oathtree, round houses, oath posts, boats, hill doors, wicker giant. They are stand-ins, so a finished model can replace each one alone. Players bump into the Oathtree's trunk and the two round rooms of each house; the sizes are in the same file. Everything else in the town stands where it stood (HC10).
- Saltgrave's bell lies at `SaltgraveScenery.BELL`, against the east cliff, and blocks players. It is ChatGPT's cracked bell, lying on its side with the crown against the cliff. ChatGPT's breathing island lies at `SaltgraveScenery.ISLAND`, far out in the west. The drowned towers stand in the sea to the north-west, out of reach, so the island has open water in front of it.
- Letters: `scripts/scenery/vow_marks.gd` (`VowMarks`) reads `data/vow_marks.json` and draws the marks. Blender scripts should read the same file. The three old boss models still have older shapes until they are rebuilt (HC-T6).

## Tasks

One at a time, in this order.

1. **HC-T1** This spec, the vision, the naming rule and the decision log. Done with this pull request.
2. **HC-T2** Words: `ShownNames`, every shown "rune" and the new names. Tested with an old bag. (HC1 to HC5) Done.
3. **HC-T3** Letters: vow marks on every stone, wall, portal, bench and banner in the game. (HC6, HC7) Done, except on models made in Blender (HC-T6).
4. **HC-T4** Hawmoor rebuilt around the Oathtree, and the training yard. (HC8 to HC10) Done with plain stand-ins. ChatGPT makes the concept pictures and the finished models (art request `hawmoor`).
5. **HC-T5** (HC8 to HC10), in four steps:
   - Saltgrave's cove, the fallen bell and the route down to the tomb. Done with plain stand-ins (art request `saltgrave-cove`), except the bell and the island, which are ChatGPT's (`specs/saltgrave-sleeper`).
   - The other ways in: the Drowned Ship and the Wreckers' Camp still have the old shapes. They wait until the owner has picked a new layout for Saltgrave.
   - Cairnmoor's first real look, with the Vow Stone (`specs/environment-art` E25, E26). Done with plain stand-ins (art request `cairnmoor`).
   - Wispmire's drowned longship becomes a ferry landing. Done with plain stand-ins (art request `wispmire-ferry`).
6. **HC-T6** New enemy, townsfolk and class models, each from its own spec (`specs/models-telegraphs`, `specs/hub-town`). (HC8)
7. **HC-T7** Older specs use the new words. Done, except `specs/saltgrave-barrow` and `specs/wispmire-hollow`: other work is changing those two, so they follow later.

Code names, file names and saved names in the specs keep the old words (HC4). The logs in `docs/` keep them too, because they record what was said at the time. Where another spec disagrees with this one about a name or a look, this spec wins. For rules, the other one wins.

## How it will be tested

- A unit test reads the shown text in data files and scripts and fails on an old word (HC1).
- A unit test fails if the town, the yard, Saltgrave's route, Cairnmoor or Wispmire draws a longship, longhouse, dragon head, round shield or banner pole (HC8).
- A unit test loads a bag as it was saved before the change and checks every item, vow and recipe (HC3). Another checks that every saved name is still in the data (HC4). Build codes use ability ids, which didn't change; their own tests (B7 to B11) still pass.
- The combat numbers in the existing tests must pass unchanged (HC5).
- Places and models are checked by eye in pictures from the player's camera (HC6, HC8 to HC10).

## Open questions

- Are the names marked [Guess] right? The two that players see most are the Tally and Corran the Unsworn.
- Hawmoor sits next to the open zone Cairnmoor, and the names sound alike. Keep both, or rename the zone?
