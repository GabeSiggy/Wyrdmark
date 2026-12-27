# Feature spec: character select

Dec 25, 2026. Gabriel asked how to make a second character, picked "Build character select", and asked for the class stones to move to Runewick. **[Guess]** marks a call made without Gabriel.

## Overview

Before this spec the game saved one character, so the creation screen only ever opened once. Now you can have several. The game starts on a screen that lists them; you pick one or make a new one.

**Out of scope:** sharing gear between characters (decided for later: only up to Blue), a shared bank, and restoring a deleted character from inside the game.

## Words used here

- **Character:** one name, look, class and everything they earned.
- **Account:** what all your characters share.

## What belongs to whom

| Each character has their own | Shared by all characters |
| --- | --- |
| Name, look, wardrobe choices, title | Unlocked cosmetics (cosmetics K16) |
| Class and loadouts | Discovered rune fusions (build-discovery B16) |
| Bag, worn gear, gold **[Guess]** | Settings and key bindings |
| Learned enchant recipes, clears, Marks, dummy trial records **[Guess]** | |
| Weekly goals, Wyrd Cache and Wyrd luck **[Guess]** | |

## Requirements

- **CH1 Pick a character.** GIVEN at least one saved character, WHEN the game starts, THEN the character select screen lists every character with name, class and gear score, shows the picked one in 3D, and starts on the one played last.
- **CH2 Play.** WHEN the player presses Play (or double-clicks a character), THEN that character arrives in Runewick with their own class, gear, bag, gold and progress, and nothing from another character.
- **CH3 New character.** WHEN the player presses New character, THEN the creation screen opens with an empty name. Begin saves a fresh character. Back returns to the list without saving.
- **CH4 First launch.** GIVEN no characters, WHEN the game starts, THEN the creation screen opens straight away and has no Back button.
- **CH5 Old save kept.** GIVEN a save from before this feature, WHEN the game starts, THEN it becomes the first character with everything it had. The old files are left as they were. This happens once.
- **CH6 Change character.** GIVEN the player is in the world, WHEN they click **Change character** in the menu (Esc), THEN their progress is saved and the select screen opens. In a dungeon or zone it warns first and needs a second click. In a party it asks them to leave the party first.
- **CH7 Delete.** WHEN the player presses Delete, THEN the screen names the character and needs a second click. The save file is renamed to `.deleted`, not erased, and its number is never used again **[Guess]**.
- **CH8 Limit.** GIVEN the largest number of characters (`max_characters` in `data/cosmetics/creation.tres`, **[Guess]**), THEN New character is greyed out and says why.
- **CH9 Class stones in Runewick.** GIVEN the player is in Runewick, WHEN they press E at a class stone, THEN their current character becomes that class and Runewick reloads. The Training Yard has no class stones any more. The prompt says "an Ogham Seer" but "a Stormcaller".
- **CH10 The hawthorn gate.** WHEN the select or creation screen shows a character, THEN they stand on a damp stone threshold between two leaning stones, under a hawthorn at dusk, with a lantern on the left and hills far behind. (Gabriel's pick of 2026-12-26, option A.)
- **CH11 Everything stands out.** THEN nothing covers the character's hands, weapon or hat, and light from the front and from behind keeps both dark and pale clothes readable.
- **CH12 New art drops in.** GIVEN `assets/models/stage/hawthorn_gate.glb` or `assets/ui/stage_far.jpg` is in the project, THEN it replaces Claude's stand-in stones and trees, or the hills, without a code change. The model stands at the origin with its lantern near (-1.5, 1.95, -0.75) metres, where the game puts the light **[Guess]**.

CH9 bends the "one class per character" decision on purpose: the stones are for testing.

## Design

- `CharacterStore` (`scripts/core/character_store.gd`) owns the files and has no scene nodes:
  - `characters/<number>.cfg`: one character.
  - `wyrdmark_account.cfg`: the shared things and who was played last.
- `Game` holds the loaded character and is the only writer. `Cosmetics` keeps the look and the unlocks in memory and asks `Game` to save.
- Files still go through `SaveFile`, so the backup and damage rules (save-files SF1 to SF4) hold for each character. In test runs `Game.store` is empty, so nothing is saved (SF5).
- `CharacterStage` (`scripts/ui/character_stage.gd`) is the 3D turntable shared by the select and creation screens. `HawthornGate` (`scripts/scenery/hawthorn_gate.gd`) builds the place around it (CH10 to CH12). Its sky and fog are in `data/scenery/character_stage.tres`.
- Co-op needs no change: friends only ever see the character you loaded.

## Tasks

1. **CT1** `CharacterStore`, loading and saving per character, old save import. (CH2, CH5, CH7) Done.
2. **CT2** Select screen, creation screen changes, menu button. (CH1, CH3, CH4, CH6, CH8) Done.
3. **CT3** Class stones move to Runewick. (CH9) Done.
4. **CT4** The hawthorn gate with stand-in art. (CH10, CH11, CH12) Done. ChatGPT's model and far view are asked for in `art/requests/screens.md`, part 2.

## How it is tested

- Unit tests in `tests/unit_tests.gd` cover the files (CH2, CH5, CH7).
- `bash tests/check.sh characters` plays through the screens with a throwaway save folder (CH1 to CH10). CH11 and CH12 are checked in pictures.
