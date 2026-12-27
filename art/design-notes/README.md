# Design notes: start here

What every design in the game is meant to be, feel like and keep, written by the Claude threads that made them. Read this page first, then the page of whatever you are about to change.

| Page | What it covers |
| --- | --- |
| This page | The mood of the whole game, and its two courts |
| [classes.md](classes.md) | Barrow Knight, Ogham Seer, Stormcaller, and what the classes and Saltgrave's enemies share |
| [weapons.md](weapons.md) | The seven weapons |
| [saltgrave.md](saltgrave.md) | Bell-Warden, Gate-Warden, Harpooner, Tidecaller, Barrow Wight |
| [wispmire.md](wispmire.md) | The 12 Wispmire creatures |
| [townsfolk.md](townsfolk.md) | Muirne, Cathal and Goban |
| [old-bosses.md](old-bosses.md) | Direction for what gets rebuilt: Brannoc, Morrigh, Corran and the old-style enemies |

**Whose words are whose.** Lines or quotes marked **Gabriel** or **Owner** come from the owner of the game. Keep to those. Everything else is Claude's intent or guess. You may argue with it: say why in your pull request.

**The pictures** show each model as it is on Dec 26, 2026: front, back and close. They are plain studio pictures, not the light of the game. To make new ones, see "Tools" in `AGENTS.md`.

**When you change a design,** update its note and picture in the same pull request.

# The Hollow Courts: look, feel and mood

Names, words and rules: `specs/hollow-courts/spec.md`. Letter shapes: `specs/hollow-courts/vow-marks.json`.

## The mood

**In one sentence:** a fairy tale told at a wake, beautiful until you notice the price.

- **[Gabriel]** The game must have its own identity. Testers said it felt a lot like Valheim, so the Viking look goes. "Dark Celtic is a great vibe."
- **[Gabriel]** Semi-realistic, not playful or blocky. The quality of a high-end indie game.
- **[Gabriel]** The owner loves the current environments and skies. Build on them.
- **It feels like:** quiet dread, old promises, grief with good manners. The courts were lovely once, and you can still see it. Monsters are people who couldn't leave.
- **It never feels like:** a Viking raid, a gore show, a bright cartoon, or a clean and shiny high fantasy. No longships, round shields, horned helmets, fur-and-brooch costumes or Norse letters.
- **Light:** cold, soft light over the whole scene, with one small warm light that draws you in. Magic glows only where a bargain is at work, so a glow always means something.
- **Colour:** peat brown, wet slate, moss, bone and undyed wool. One strong accent per place. Hawthorn-berry red belongs to Hawmoor.
- **Shapes:** crooked, grown, woven, knotted, lopsided. Moon, open ring, spiral and antler.
- **Touchstones:**
  - Fairy mounds, with a lit door in the hill.
  - The drowned city of Ys, whose bells still ring under the sea.
  - The Wild Hunt crossing the winter sky.
  - The changeling left in a cradle.
  - Rag trees, hung with ribbons for wishes.

## Scale across the game

**[Gabriel]** Aim for the overwhelming height and depth of the [Salt Court paintings](https://github.com/GabeSiggy/Wyrdmark/pull/71) in playable spaces. Give players places they can cross and fight through beneath towering structures. Let a narrow approach open onto a room whose far side they can reach. Familiar doors, stairs and people show how enormous it is.

**Vary boss size deliberately.** Reserve colossal bodies for encounters that benefit from them. A tall human, a grotesquely distorted figure or a group can hold an immense room. A lone Tollman beneath building-sized scales is one way to make the room carry the weight. Treat that as an example, not a settled design.

While Gabriel and Claude work out mechanics, leave final heights, proportions and movement open. The Nine may need floating bodies for their formations. Confirm that with the fight design before rigging. From the normal play camera, check that players can see the cast, reach the target and read the floor even beside the largest creature.

## The two courts

### The Salt Court (Saltgrave Barrow)

- **[Gabriel]** The drowned wear seaweed, coral and barnacles. Their bodies follow real drowning: blue-purple and swollen with water.
- **Story:** a proud harbour city whose king, Corran, swore a vow to the sea and broke it. The sea came to collect. The watch still walks its rounds, and the great bell still rings under water.
- **Mood:** heavy, cold and loyal. The sadness of people still doing their jobs.
- **Colours:** slate blue, green bronze, blue-violet skin, faded sea-teal cloth. Accent: red coral.
- **Materials:** corroded bronze, shell, wet rope, salt-crusted stone, barnacles in clumps where water reaches.
- **Shapes:** round towers, broken arches, bells, big and heavy forms.
- **Exception:** the Barrow Wight is older than the flood. It is dry: bone, dust, cracked skin and raven feathers. No sea growth.

### The Wispmire court (Wispmire Hollow)

- **Story:** Queen Síofra collects names. Guests who gave her theirs forgot the way home, and the bog kept them.
- **Mood:** sly, hushed and pretty. Saltgrave crushes you; Wispmire smiles and leads you astray.
- **Colours:** peat black, tea brown, moss, pale straw. Accent: the pale gold-green of a wisp.
- **Materials:** tanned bog skin, roots, moss, antler, moth wings, thin old gold, wicker lanterns.
- **Shapes:** thin, tall, bent, thorny. Things that look like a person until they turn round.
- **Never:** coral, barnacles or bronze armour. Bog dead are brown and leathery. The Drowned Ferryman is the one exception: his skin is blue-violet and swollen, with bog weed.

**To tell them apart in one look:** Salt Court is wide, heavy, blue and bronze. Wispmire is thin, crooked, brown and lantern-lit.

## Three checks before a design is finished

1. Cover the colours. Would the outline fit in a Viking game? If yes, change it.
2. Can you say in one sentence what this person promised, or lost?
3. From the player's camera, 5 to 8 metres away, does the attack pose still read?
