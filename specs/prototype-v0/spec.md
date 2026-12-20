# Prototype v0: Stormcaller, Training Yard and greybox Saltgrave Barrow

Status: built 2026-12-16, waiting for Gabriel's playtest. Every guess is in `docs/ASSUMPTIONS.md`.

## Goal

A first playable build to test whether the core loop feels good: soak enemies, chain lightning, manage the Rune Slate, and fight through the v1 dungeon solo. It is a slice of three bigger specs, so this file only says which of their requirements it covers and how.

## Scope

**In:** the Stormcaller's base kit (10 abilities), shared combat frame (GCD, cooldowns, casting, Rune Slate, Soaked, hybrid targeting), a Training Yard, all 7 areas of Saltgrave Barrow as greybox, 9 trash types plus adds, all 3 bosses with their solo variants, Normal and Hard, feats, Wyrd luck, loot rolls shown on screen, checkpoints and wipes.

**Out:** multiplayer and the duo/trio variants, equipping gear (loot goes into a simple bag but can't be worn yet), the gearing systems (enchanting, runes on gear, salvage), art and audio, every class's extra abilities and combos. (The Barrow Knight and Ogham Seer base kits were added on 2026-12-17: classes spec T8 and T9.)

## Requirements covered

From `specs/classes-combat/spec.md`:

| ID | Status | How |
| --- | --- | --- |
| C1 Global cooldown | Done | `CooldownTracker.gcd_length`; tested |
| C2 Tab target and reticle | Done | `TargetSelector`; T switches which wins |
| C4 Carving | Done | `RuneSlate.carve`; tested |
| C5 Spending | Done | `RuneSlate.spend`, `StormcallerCombat._call_the_thunderhead`; tested |
| C8 Soaked chains | Done | `ChainLogic.pick_chain`; tested and seen in the yard |
| C10 Lone Path | Solo only | `Player.lone_path_*`, values in `combat_tuning.tres` |
| C11 Solo cheat death | Not needed yet | No cheat-death abilities in this build |
| C12 Encounter fail | Solo | Death = wipe, reset to checkpoint |
| C14 Interrupts | Done | Thunderclap; enemies get a 3s lockout |
| C15 Data-driven | Done | Every ability, enemy, boss and loot table is a `.tres` |

From `specs/saltgrave-barrow/spec.md`:

| ID | Status | How |
| --- | --- | --- |
| D2 Party size lock | Partly | Scaling reads `Game.party_size` (always 1 for now) |
| D3 Wipes | Done | `DungeonRun._on_player_died` |
| D4 Clear | Done | Clear time, portal home, clear counted |
| D5 Soaked from water | Done | `WaterZone`, checked by players and enemies |
| D6 Enemy lightning on Soaked players | Solo part | Soaked players take +20% from enemy lightning; chaining between players needs a group |
| D7 Tide stages | Done | Drowning Stair rises after each pack |
| D8 Brannoc's cover | Done | `Wreckage.blocks` |
| D10 Devour | Done | `Morrigh._devour` |
| D12 Name Runes | Done | `Runestone`, `Hrafnkel.on_name_carved` |
| D13 Unwriting | Done | `Hrafnkel._unwriting` |
| D14 Solo safety | Done | Damage never stops the carve |
| D15, D16 Feats | Done (7 of 8) | `DungeonRun` feat tracker |
| D17 to D19 Loot | Done | `LootRoller`; tested |
| D20 Hunt Rune | Done | `RunePickup`, `Grave`, `Hrafnkel` |
| D21 Hand graves | Solo part | Snatch the rune |
| D22 Bindrune Seal | Solo part | Step on a grave to break it |
| D24 Judgment | Solo part | Dodgeable circle |
| D1, D9, D11, D23 | Not built | Need the hub, or 2+ players |

## Design

- **Scenes:** `scenes/training_yard.tscn` (start) and `scenes/saltgrave_barrow.tscn`. Each has one script in `scripts/levels/` that builds the level from shapes.
- **Player:** `Player` (movement, camera, health, water, crowd control) with two children: `TargetSelector` and `StormcallerCombat` (mana, GCD, casts, abilities, Rune Slate, damage meter).
- **Enemies:** `EnemyBase` (health, auras, casting, Soaked, pulls) → `TrainingDummy`, `Enemy` (trash AI from `EnemyData`), `BossBase` → `Brannoc`, `Morrigh`, `Hrafnkel` (numbers from `BossData`, with a `variants` map by party size).
- **Dungeon:** `DungeonRun` (sections, checkpoints, feats, loot, waves, F11 skip), `Pack`, `WaterZone`, `Telegraph` (red ground warnings), and interactables (`Portal`, `Wreckage`, `HungryGlyph`, `StoneCircle`/`OghamStone`, `Grave`, `RunePickup`, `Runestone`).
- **Data:** `data/abilities/stormcaller/`, `data/enemies/`, `data/dungeons/saltgrave/` (`dungeon.tres` scaling, `loot.tres`, `bosses/*.tres`), `data/tuning/combat_tuning.tres`.

## Tasks

- [x] P1 Godot project skeleton, input map, camera, movement (classes T1)
- [x] P2 Auras, cooldowns, Rune Slate, chain logic, with unit tests (T2, T3, T5)
- [x] P3 Ability `.tres` format; Stormcaller kit from data (T4, T6)
- [x] P4 HUD: unit frames, action bar, cast bar, Slate, reticle, meter, log (T11)
- [x] P5 Training Yard with Drenched dummies and a tide pool
- [x] P6 Trash AI with telegraphs, interrupts and packs (T7, DT3)
- [x] P7 Saltgrave greybox, water and tide stages, waves (DT1, DT2, DT6, DT8)
- [x] P8 Brannoc solo (DT4)
- [x] P9 Stonecircle and Morrigh solo (DT6, DT7)
- [x] P10 Hrafnkel solo, all three phases (DT9)
- [x] P11 Feats, Wyrd luck, loot rolls, run flow (DT10 to DT12)
- [x] P12 Self-playing tests: full dungeon clear and a balance run
- [x] P13 Assumption review batch 1 to 3: spell queue, Rest, new keys, locked-target default, solo ghost timer, Unwriting soft wipe, F7 test gear levels
- [x] P14 Simple bag: boss loot is saved (30 slots, materials stack, B to open)
- [x] P16 One-shot testing mode on F10 so bosses can be skipped through (A80)
- [ ] P15 Gabriel's playtest and tuning pass (DT13)
