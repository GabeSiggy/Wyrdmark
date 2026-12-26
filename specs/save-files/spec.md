# Feature spec: safe save files

Dec 25, 2026. Written with the code during the repo clean-up Gabriel asked for. **[Guess]** marks a call made without Gabriel.

## Overview

The game keeps small files on the player's PC: one per character, one for what all characters share, and settings (`specs/character-select` lists them). Before this spec, a crash while saving or one damaged file could wipe your progress, and running the tests on your own PC could overwrite your real save.

**Out of scope:** cloud saves, and saves you can move between PCs.

## Words used here

- **Backup**: the save before the current one, kept next to it with `.bak` on the end.
- **Damaged file**: a save the game can't read, or one that is empty. A power cut can cause either.

## Requirements

- **SF1 Saving is all or nothing.** GIVEN an existing save, WHEN the game saves, THEN it writes a new file first and swaps it in only when that worked, and the previous save is kept as the backup.
- **SF2 A damaged save falls back.** GIVEN a damaged save and a good backup, WHEN the game loads, THEN it uses the backup.
- **SF3 Nothing is thrown away.** GIVEN a damaged save, WHEN the game loads, THEN the damaged file is kept with `.broken` on the end, so it can still be looked at. Only the newest damaged file is kept **[Guess]**.
- **SF4 One bad value doesn't stop the rest.** GIVEN a save where one value is missing or is the wrong kind (text where a number belongs), WHEN the game loads, THEN that value gets its default and everything else loads.
- **SF5 Tests never touch real saves.** GIVEN any test run, THEN the game doesn't read or write the player's save files.

## Design

- All of it lives in `scripts/core/save_file.gd` (`SaveFile`). `CharacterStore` and `Settings` save and load only through it.
- `SaveFile.is_test_run()` is the one place that decides whether this is a test (SF5). As a second safety net, `tests/check.sh` gives every test its own empty save folder.

**For new features:** to save something new, read it with `SaveFile.value(...)` and a default. Don't open a `ConfigFile` yourself.

## Tasks

1. **SF-T1** `SaveFile` with backup, recovery and defaults, used by all three saves. (SF1 to SF4) Done.
2. **SF-T2** Tests skip real saves. (SF5) Done.

## How it is tested

`tests/unit_tests.gd` covers SF1 to SF4 with real files in a temporary place. SF5 was checked by hand: after unit, hub and weekly runs, none of their save folders held a save file.
