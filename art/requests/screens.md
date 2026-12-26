# Screens: menus, character screen, results, compass

**Kind:** make. **Status:** open. One pull request per part. Folder: `art/screens/`.

**[Gabriel]** marks the owner's wishes. The rest is Claude's guess.

## 1. Menus: four new ideas

**[Gabriel]** is not a fan of the three on [the board](../visual-audit/concepts/interface.jpg). The paper ledger was the least bad one. The owner wants four or more new options.

- Paint **the same screen** each time: the workshop, with a list on the left, the chosen item, its cost and one button. Use the game's own words, and no letters from other alphabets.
- Make the four really different in material and shape. Some starting points: things tied to the Hollow Courts (woven cloth and ribbons, carved bone and bronze, pressed leaves and wax, water and light), or a page that belongs to the person you talk to.
- Each one must work for three cases: a shop, the settings, and a window you open in the middle of a dungeon.
- Text at 1600 x 900 must be easy to read. Decoration stays out of the text.
- Send them as **one proposal** with four options.

## 2. The character screen: the hawthorn gate

**[Gabriel]** picked the damp stone gate under a hawthorn (A on [the board](../visual-audit/concepts/places.jpg)), so build it.

| File | What | At most |
| --- | --- | --- |
| `assets/models/stage/hawthorn_gate.glb` | Stone threshold to stand on, about 3 m wide, a low arch or two leaning stones, the hawthorn over it, one lantern | 60,000 triangles |
| `assets/ui/stage_far.jpg` | The far view behind it: evening sky, hills, small town lights, out of focus | 2048 x 1024 |

The character stands at the origin and turns. Nothing may cover the hands, the weapon or the hat, and the Stormcaller floats. Light parts and dark parts behind the figure, so both black hair and pale robes stand out.

## 3. After the dungeon: two tabs

**[Gabriel]** picked two tabs, results and loot, and wants fun numbers for the group to laugh about: feats, highest hit, least damage taken, most jumps.

Paint both tabs for a group of three and for five. Give each funny award a small picture and a name in the voice of the world. Wait with the frame's material until the owner has picked a menu style.

## 4. The compass

**[Gabriel]** wants a thin compass at the top, a bit like Skyrim's, with icons for shops and buildings, but quieter. Draw the strip and white icons at 64 x 64 for: anvil (workshop), scales (market), book (recipes), chest (bank), notice board, Saltgrave, Wispmire, Cairnmoor, training yard, party member, marked goal. Each must be clear at 20 pixels.
