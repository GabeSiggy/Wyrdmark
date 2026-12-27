# How fights look: hits, ground effects and gear

**Kind:** make. **Status:** open. One pull request per part. Folder: `art/combat/`.

**[Gabriel]** marks the owner's wishes. The rest is Claude's guess.

## 1. Spell hits: two versions to try in the game

**[Gabriel]** wants to see both B (one sharp flash, then a fading trace) and C (each magic has its own mark) in the game before picking, and more than only lightning. [The board](../visual-audit/concepts/magic.jpg) shows the lightning.

Paint one sheet per version, with the same hit for each kind of magic: lightning, water, grave magic, healing, nature (with a stone version) and a plain weapon hit. Show three moments: the hit, a fifth of a second later, and the trace that stays.

Then make the textures in `assets/fx/hits/`, PNG with a see-through background. Paint them in **white and greys**, because the game adds the colour. The kinds are `lightning`, `water`, `grave`, `healing`, `nature`, `stone` and `weapon`.

| File | What | Size |
| --- | --- | --- |
| `<kind>_flash.png` | The flash of the hit | 512 x 512 |
| `<kind>_trace.png` | What version B leaves in the air at the hit | 512 x 512 |
| `<kind>_piece.png` | One loose piece that version C moves around: one leaf, one drop, one bone fleck | 256 x 256 |

Claude's own drawings are at the same paths now, as stand-ins. Replace them. [Version B](combat-look-reference/hits-b.jpg) and [version C](combat-look-reference/hits-c.jpg) show them in the game: each row is one kind, left to right in time. Say what you would change in how they move, too. Claude builds both versions with a switch, so the owner can try them in the training yard. Damage and timing don't change.

## 2. Ground effects: every ability has its own

**[Gabriel]** wants it the way the game SMITE does it: every ability that covers ground shows its own shape. For bosses, a warning only where it makes sense, because learning a boss is part of the fun. Cast bars stay.

- Draw the ground shape for each class's area abilities. The names are in `data/abilities/`. A circle of roots should look like roots, not like a green disc.
- Start from the ring of leaves the owner picked: thin edge, clear middle, small signs that point inward.
- **Friend and enemy must differ in shape, not only in colour,** because some players can't tell red from green. Enemy edges stay solid and unbroken.
- Files: `assets/fx/ground/<ability_id>.png`, 1024 x 1024, seen from above, in white and greys, clear middle. The outer edge of the ring touches the edge of the picture exactly, because that is where the effect ends. Without a file, the game shows one simple sign per kind of magic, as in [this picture](combat-look-reference/ground.jpg). The last one is the cracked ground that a boss attack without a red shape leaves behind.
- First a sheet with four per class. Draw nothing for boss attacks yet: a list of which boss attacks keep their warning goes to the owner first. Then stop, so Claude can test them on the ground.

## 3. Gear with choices

**[Gabriel]** loves collecting looks and wants as much freedom as possible with outfits. All three finishes on [the board](../visual-audit/concepts/surfaces.jpg) are wanted: sharp and clean, one colour accent, and well used. So each becomes a choice in the Wardrobe.

Paint one outfit per class in all three finishes, from the front and at 8 metres. Say which parts could be swapped one by one (head, shoulders, chest, hands, legs, cloak, weapon) without holes or clipping. Then stop. Claude plans the Wardrobe from this.
