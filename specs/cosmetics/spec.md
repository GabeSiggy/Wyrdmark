# Spec: character creation and cosmetics

Draft, 2026-12-20. Gabriel's lead-designer list asked for character creation, transmog, dyes and titles from feats, with one rule above all: **every cosmetic is earned in the game and none is ever sold or gives power.** \[Guess\] marks a call made without Gabriel.

## Words used here

- **Cosmetic:** anything that changes only how you look: an outfit, a helm look, a weapon look, a dye or a title.
- **Transmog (wardrobe):** wearing the *look* of a piece you unlocked while your real gear keeps its stats. The window you do it in is the **Wardrobe** (press **U**).
- **Dye:** a colour you can paint on your outfit. Each outfit has two dye channels: **main** (the cloth or plate) and **trim** (edges, belts, hood).
- **Title:** a short name such as *Wreck-Warden* that shows under your name above your head.
- **Unlock:** a cosmetic you have earned. Unlocks are kept forever and shared by every class (account-wide).

## Goals

- First launch feels like starting an MMO: you name your character, pick a class and choose how they look, with a live 3D preview.
- Something to chase that is not power: boss loot, feats and clears unlock looks, dyes and titles (vision pillar 4, "Always something to chase").
- No shop. Every cosmetic lists how to earn it in the game, and a cosmetic never changes a number in combat.
- Stay cheap on the weak laptop: the same simple shapes as the class models (models spec V13), no textures.

**Out of scope for now:** mounts, pets, a collections screen for everything, multiple character slots, hairstyles beyond simple shapes, a body-type slider (open question), showing other players' looks (comes with multiplayer).

## Character creation

The creation screen opens on first launch, before the Training Yard. A turntable shows your character; every change rebuilds it at once.

| Choice | Options | Notes |
| --- | --- | --- |
| Name | 3 to 16 characters: letters, plus at most one space, apostrophe or hyphen inside the name | Shown above your head |
| Class | Barrow Knight, Ogham Seer, Stormcaller | Class stones in the Training Yard still switch class while testing |
| Build | Slim, Standard, Broad | Shoulder and limb width only |
| Height | Short, Average, Tall | Looks only; your hit box never changes |
| Skin tone | 8 tones | List in `data/cosmetics/creation.tres` |
| Face markings | None, Woad stripes, Brow band, Cheek spirals, Rune mark | Celtic woad paint in blue |
| Hair style | Bald, Cropped, Long, Braids, Topknot, Mohawk | Helms and hoods hide the top; long hair and braids still show below |
| Hair colour | 8 colours | |
| Beard | None, Short, Long, Braided | |

A **Random** button rolls every look choice (not the name or class). **Begin** is greyed out until the name is valid and says why.

## Wardrobe, dyes and titles

Each class keeps its own wardrobe (head, outfit, weapon, main dye, trim dye), so switching class at a class stone brings back that class's look. Your title is shared by every class.

| Slot | Starter looks (everyone) | Earned looks |
| --- | --- | --- |
| Head | Class helm or hood, Bare head | Rune Circlet, Drowned Jarl's Helm, Crown of the Unwritten |
| Outfit | Class armour, Traveller's Garb | Wreckwalker Gear, Rune-Gnawed Mantle, Barrow King's Hauberk |
| Weapon | Class weapon | Witchbone Staff, Unwritten Staff (Seer and Stormcaller), Tide-Forged Greatsword (Knight) |

- **Dyes:** 7 starter dyes (Class colours, Ash Grey, Peat Brown, Woad Blue, Heather Purple, Moss Green, Bone White) plus earned ones. A dye is an unlock, not a potion: once earned you can use it on any outfit, as often as you like. \[Guess\]
- **Titles:** one for each Saltgrave feat (first completion), plus titles for clear counts and the first Hard clear.

The full list, with names, sources and colours, lives in `data/cosmetics/catalog.tres`.

## How cosmetics are earned

| Source | Example | When it unlocks |
| --- | --- | --- |
| Starter | Traveller's Garb, Ash Grey | From the start |
| Boss loot | Drowned Jarl's Helm | The first time that item drops for you, even if your bag is full |
| Feat | *Wreck-Warden* title (Shipshape) | The moment the feat completes, even if the run fails later |
| Clears | *Barrow-Delver* title (10 clears) | When the clear is recorded |
| Hard clears | Tide-Forged Greatsword | When the Hard clear is recorded |
| Boss kill | Drowned Teal dye (kill Brannoc) | First kill of that boss, any difficulty |

Following the naming rule, only Saltgrave's own sources give Saltgrave-themed cosmetics. Starters and the Rune Circlet use world-wide names.

## Requirements

**Character creation**

- **K1 First launch.** GIVEN no character is saved, WHEN the game starts, THEN the creation screen opens instead of the Training Yard. Autotests skip it and use a default character.
- **K2 Name rules.** GIVEN a name, WHEN it is shorter than 3 or longer than 16 characters, has digits or symbols, starts or ends with a space, apostrophe or hyphen, or has more than one of them, THEN Begin stays greyed out and the screen says which rule failed.
- **K3 Look choices.** GIVEN the creation screen, WHEN the player changes class, build, height, skin tone, markings, hair style, hair colour or beard, THEN the preview model rebuilds at once with that choice.
- **K4 Random.** WHEN the player presses Random, THEN every look choice is rolled from its list and the name and class stay.
- **K20 Starting look.** GIVEN a new character, WHEN the player picks a class and has not changed a look choice yet, THEN the preview starts with that class's own look (the Stormcaller's long white beard, for example). Choices the class doesn't name are random. After the first change, switching class keeps the player's choices. Existing characters are never changed.
- **K5 Saved.** WHEN the player presses Begin, THEN the name, class and look are saved and the Training Yard loads; after restarting the game the same character loads without the creation screen.
- **K6 Mirror.** GIVEN the Training Yard, WHEN the player uses the Mirror (E), THEN the creation screen opens in edit mode, the class is shown but locked, Cancel keeps the old look, and Save keeps the new one. Changes are free.

**Wardrobe and dyes**

- **K7 Slots.** GIVEN the Wardrobe (U), WHEN the player picks an unlocked look for head, outfit or weapon, THEN the model shows it at once and is saved for the current class.
- **K8 Bare head.** WHEN the head slot is Bare head, THEN the hair, face and markings show.
- **K9 Class fit.** GIVEN a look limited to some classes (a staff), WHEN another class opens the Wardrobe, THEN it is not listed for that class.
- **K10 Dyes.** WHEN the player picks an unlocked main or trim dye, THEN the outfit's main or trim parts take that colour. "Class colours" brings back the default.
- **K11 Per-class wardrobe.** GIVEN a wardrobe set on one class, WHEN the player switches class and back, THEN each class shows its own saved looks.

**Titles**

- **K12 Feat titles.** GIVEN a feat completes for the first time ever, THEN its title unlocks and a gold message says so.
- **K13 Active title.** WHEN the player picks a title (or None) in the Wardrobe, THEN it shows under their name above their head and is saved.

**Earning and fairness**

- **K14 Every cosmetic has an in-game source.** GIVEN the catalog, THEN every entry has a source of starter, loot, feat, clears, hard clears or boss kill, and every loot source names an item in the loot table. The tests fail otherwise.
- **K15 No power.** GIVEN any cosmetic is worn, THEN no health, damage, speed, mana or other combat number changes. Cosmetic data has no stat fields.
- **K16 Unlocks are kept.** GIVEN an unlock, THEN it is saved at once, is shared by every class, and is never lost (not by death, class switch or bag space).
- **K17 Locked looks show how to earn them.** GIVEN a locked cosmetic, WHEN the Wardrobe lists it, THEN it is greyed out and shows its source, such as "Feat: Shipshape" or "Drops from Hrafnkel".
- **K18 Run summary.** GIVEN cosmetics unlocked during a run, WHEN the end-of-run screen shows, THEN it lists them under "New in your wardrobe".
- **K19 Nameplate.** GIVEN the player, THEN their name, and their title if they picked one, float above their head.

## Design (Godot)

| Piece | File | Job |
| --- | --- | --- |
| `CosmeticItem` | `scripts/cosmetics/cosmetic_item.gd` | One cosmetic: id, kind (look, dye, title), slot, classes, name, colour, source and source id/count. No stat fields (K15). |
| `CosmeticCatalog` | `scripts/cosmetics/cosmetic_catalog.gd` | All cosmetics, lookups, and `problems()` that checks K14. Data in `data/cosmetics/catalog.tres`. |
| `CreationOptions` | `scripts/cosmetics/creation_options.gd` | Lists for builds, heights, tones, hair and beards, and name length. Data in `data/cosmetics/creation.tres`. |
| `CharacterLook` | `scripts/cosmetics/character_look.gd` | Pure data: name, body choices, per-class wardrobe and title. Name check (K2), random roll (K4), save and load. Builds the dictionary `ClassModel` reads. |
| `CosmeticCollection` | `scripts/cosmetics/cosmetic_collection.gd` | Pure logic: what is unlocked, progress records (feats ever done, bosses killed, items looted), and `refresh()` that returns new unlocks. |
| `ClassModel` | `scripts/models/class_model.gd` (models spec V13) | Reads build, height, skin, hair, beard, markings, head, outfit, weapon and dyes from the look dictionary. |
| Creation screen | `scenes/character_creation.tscn`, `scripts/ui/character_creation.gd` | K1 to K6. |
| Wardrobe | `scripts/ui/wardrobe_panel.gd` | K7 to K13, K17. Opened with U. |
| Mirror | `scripts/levels/mirror.gd` | K6. In the Training Yard next to the class stones. |
| Game | `scripts/core/game.gd` | Holds the look and collection, saves them, `record_feat()`, `record_boss_kill()`, `record_loot()`; `class_look()` now applies the wardrobe. |

Unlocking is driven by events the dungeon already has (feat complete, boss defeated, loot rolled, clear recorded), so fights need no cosmetic code. Saves go in the same `user://wyrdmark_save.cfg`, section `character`. Autotests never overwrite your saved look or unlocks.

## Tasks

1. **KT1** Spec (this file) and assumptions A170 to A179.
2. **KT2** Pure logic and data: `CosmeticItem`, `CosmeticCatalog`, `CreationOptions`, `CharacterLook`, `CosmeticCollection`, the two `.tres` files, unit tests. (K2, K4, K9, K14, K15, K16)
3. **KT3** `ClassModel` reads the look: body, hair, beard, markings, every head, outfit and weapon look, dyes. (K3, K8, K10)
4. **KT4** Creation screen, first-launch check and the Mirror. (K1 to K6)
5. **KT5** Wardrobe panel, nameplate, unlock hooks in the dungeon and run summary. (K7, K11 to K13, K16 to K19)
6. **KT6** `--autotest=cosmetics`: screenshots of the creation screen, every look on every class, and the wardrobe.

## Open questions

- [ ] Should there be a body-type choice (for example a narrower or curvier frame) besides Build and Height?
- [ ] One character per class (the 2026-12-15 decision) means the class stones should become a character select screen with several saved characters. When?
- [ ] Are dyes unlimited once earned (GW2 style, the guess here), or a consumable you collect?
- [ ] Should a few looks come only from Hard mode or from all 8 feats in one run, as a show-off reward?

## How to test

- Unit tests (K2, K4, K5, K9 to K12, K14 to K16): `godot --headless --path . -s tests/run_tests.gd`
- Play-through check with screenshots (K2 to K5, K7, K9, K11, K13 to K15, K17, K19):
  `godot --path . res://scenes/character_creation.tscn -- --autotest=cosmetics`
  Screenshots land in `user://screenshots/cosmetics_*.png`. Copies are in `docs/screenshots/cosmetics/`.
- By hand: delete `wyrdmark_character.cfg` from Godot's user folder (Project > Open User Data Folder) and run the game to see the first-launch screen. In the Training Yard, walk to the Mirror west of the class stones and press E, or press U for the Wardrobe.
