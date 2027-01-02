# Screens: menus, character screen, results, compass

**Kind:** make. **Status:** open. One pull request per part. Folder: `art/screens/`.

**[Gabriel]** marks the owner's wishes. The rest is Claude's guess.

## 1. Menus: four new ideas

**[Gabriel]** is not a fan of the three on [the board](../visual-audit/concepts/interface.jpg). The paper ledger was the least bad one. The owner wants four or more new options.

- Paint **the same two screens** each time: the workshop (a list on the left, the chosen item, its cost and one button) and the results after a dungeon. Use the game's own words, and no letters from other alphabets.
- Make the four really different in material and shape. The three before were all "a panel with a border". The ledger came closest because it is a real object. So start from things that exist in this world: stretched hide, bark, woven cloth, a carved oath board, wax and thread.
- Each one must work for three cases: a shop, the settings, and a window you open in the middle of a dungeon.
- Text at 1600 x 900 must be easy to read. Decoration stays out of the text.
- Send them as **one proposal** with four options.

## 2. The character screen: the hawthorn gate

**[Gabriel]** picked the damp stone gate under a hawthorn (A on [the board](../visual-audit/concepts/places.jpg)), so build it.

| File | What | At most |
| --- | --- | --- |
| `assets/models/stage/hawthorn_gate.glb` | Stone threshold to stand on, about 3 m wide, a low arch or two leaning stones, the hawthorn over it, one lantern | 60,000 triangles |

The character stands at the origin, on top of the threshold, so the top of the threshold is at height 0. The game's lantern light is at x -1.5, y 1.95, z -0.75 metres, so hang the lantern there. The far view is no longer a picture: since Jan 2, 2027 the gate is an island in a night lake with the Great Hawthorn behind it (`specs/title-screen/spec.md`). Keep the gap between the two stones open, because the camera flies through it. The character turns. Nothing may cover the hands, the weapon or the hat, and the Stormcaller floats. Light parts and dark parts behind the figure, so both black hair and pale robes stand out.

## 3. After the dungeon: tabs

**[Gabriel]** picked two tabs, results and loot, and wants fun numbers for the group to laugh about: feats, highest hit, least damage taken, most jumps.

Claude suggests three tabs **[Guess]**: Results with the feats, Party with the funny awards, and Loot. Everyone gets at least one award. Paint them for a group of three and for five. Give each funny award a small picture and a name in the voice of the world.

The award pictures are `assets/ui/icons/<name>.png`, 64 x 64, white on a see-through background, because the game adds the colour. Names: `best_hit`, `damage`, `healing`, `least_taken`, `most_taken`, `jumps`, `interrupts`, `deaths`, `road` (walked the furthest), `wet` (longest in water), `rest` (sat the longest), `so_close` (for whoever won nothing).

Wait with the frame's material until the owner has picked a menu style.

## 4. The compass

**[Gabriel]** wants a thin compass at the top, a bit like Skyrim's, with icons for shops and buildings, but quieter. Paint the strip once in a view of the town. The icons are `assets/ui/icons/<name>.png`, 64 x 64, white on a see-through background. Each must be clear at 20 pixels. Claude's simple drawings stand in until your file with the same name is there.

Names: `workshop`, `market`, `recipes`, `vow_bench`, `weekly_board`, `portals` (the travel circle seen from afar), `saltgrave`, `mark_stone` (where you choose a harder run), `wispmire`, `cairnmoor`, `training_yard`, `dummies`, `class_stones`, `mirror` (the wardrobe), `party_member`.
