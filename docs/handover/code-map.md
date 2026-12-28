# Map of the game's code

Where things live, how to start each place, and how to do the usual jobs. The specs explain why; this page only helps you find things.

## Four parts that are always loaded

| Name | File | What it holds |
| --- | --- | --- |
| `Game` | `scripts/core/game.gd` | The current character: class, gear, gold, difficulty (`Game.mark`, 0 is Normal). Changes levels with `change_level()`. Scales enemies with `enemy_health_scale()` and `enemy_damage_scale()` |
| `Settings` | `scripts/core/settings.gd` | Options, keys, controller, graphics quality |
| `Cosmetics` | `scripts/cosmetics/cosmetics.gd` | Looks of characters |
| `Net` | `scripts/net/net.gd` | Online play, and the game version that friends must share |

## Folders

| Folder | What is in it |
| --- | --- |
| `scripts/combat/` | `ClassCombat` is the shared base of every class. Each class has `<class>_combat.gd`. `rune_slate.gd` is the Tally (the three vow slots). `loadout.gd` holds the rules for abilities on keys |
| `scripts/bosses/` | `boss_base.gd`, and one script per boss. Senan and the Nine are in `salt_court/`. `harbour_brannoc.gd` is Brannoc in his shipyard; `brannoc.gd` is his old fight |
| `scripts/dungeon/` | `dungeon_run.gd` runs any dungeon. `saltgrave_run.gd`, `salt_court/` and `wispmire/` add their own parts. `marks/` is the difficulty ladder |
| `scripts/enemies/` | `enemy_base.gd` and special enemies |
| `scripts/levels/` | One script per place. Levels are built by code; the `.tscn` files are nearly empty |
| `scripts/scenery/` | How places look |
| `scripts/models/` | How characters look and move |
| `scripts/hub/` | Shops, workshop, dungeon entrances in Hawmoor |
| `scripts/items/`, `scripts/progression/` | Gear, vows on gear, recipes, weekly goals |
| `scripts/ui/` | All screens. `hud.gd` is what you see while playing |
| `scripts/zone/` | Cairnmoor's events and weather |
| `data/` | Every number: abilities, enemies, bosses, loot, tuning. Change these first |
| `tests/` | Unit tests, self-playing tests, bots |
| `tools/` | Scripts that make models, sounds and textures |
| `prototypes/saltgrave_layouts/` | Looks old, but the Salt Court is built on it. Keep it |

Old words in file names: `runewick` is Hawmoor, `hrafnkel` is Corran, `rune` is vow.

## Start a place directly

```
godot --path . res://scenes/salt_court.tscn -- --class=barrow_knight --party=1
```

| Scene | Place |
| --- | --- |
| `character_select.tscn` | The normal start |
| `runewick.tscn` | Hawmoor |
| `training_yard.tscn` | Training Yard |
| `salt_court.tscn` | The Salt Court, the baseline dungeon |
| `salt_court_trial.tscn` with `--room=senan`, `nine`, `oran` or `dahan` | One new boss alone |
| `saltgrave_barrow.tscn` | Old Saltgrave Barrow |
| `wispmire_hollow.tscn` | Wispmire Hollow |
| `cairnmoor.tscn` | Cairnmoor |

If a fresh save sends you to character creation, make a character once and start again.

Useful extras after the `--`: `--class=stormcaller` (or `barrow_knight`, `ogham_seer`), `--mark=3`, `--party=4` (enemies as for four players), `--start=<id>`. Two games on one PC: start one with `--host` and one with `--join=127.0.0.1`.

**In the game:** F1 opens the admin panel (best gear, god mode, no cooldowns, go to a boss). P abilities, B bag, O party, L last results, J recipe book, U wardrobe, Esc menu.

## The usual jobs

- **Change a number:** find it in `data/`. Abilities are in `data/abilities/<class>/<id>.tres`, bosses in `data/dungeons/`, everything shared in `data/tuning/`.
- **New ability:** a `.tres` in `data/abilities/<class>/`, its effect in the class's combat script, its id at the end of `pool` in `data/classes/<class>.tres`, a line in `data/ui/ability_art.tres`, a picture in `assets/ui/abilities/`. Unit tests tell you what you forgot.
- **New enemy:** a `.tres` in `data/enemies/`, a model, a place in a pack.
- **New boss move:** copy a move of the same kind in that boss's script. Numbers go in the boss `.tres`. It must also work for friends: see rule 10 in `specs/online-coop/spec.md`.
- **New trial of a class idea:** copy how the balance-scale Knight is switched on (`scripts/combat/balance_knight_combat.gd` and the Balance Stone in the Training Yard).
- **New guess:** add a row with the next free number in `docs/ASSUMPTIONS.md`. A unit test fails on doubles.
- **New test:** see the end of `.claude/skills/verify-wyrdmark/SKILL.md`.
