---
name: verify-wyrdmark
description: How to prove a Wyrdmark change works by running the real game without a window, with self-playing tests and screenshots. Use after any change to scripts, data or scenes, and before opening a pull request.
---

# Verify Wyrdmark

## Get ready

`godot --version` must say 4.8. If it's missing in a cloud session, download it the way `.github/workflows/checks.yml` does and set `GODOT` to its path.

## Run

```
bash tests/check.sh unit          # seconds
bash tests/check.sh dungeon hub   # only these self-playing tests
bash tests/check.sh               # everything, about 2 to 3 minutes
```

Run the tests for what you changed while you work, and everything once before the pull request. If some fail, run only those again after each fix. Full logs are in `/tmp/wyrdmark_checks/`.

| You changed | Run |
| --- | --- |
| Pure rules (loot, cooldowns, runes, saves) | `unit` |
| A class or ability | `classes-knight classes-seer pool-stormcaller pool-knight pool-seer combos-stormcaller combos-knight combos-seer queue mana` |
| Bosses, enemies, the dungeon | `dungeon dungeon-knight dungeon-seer unwriting fixes marks models` |
| Threat, party buffs, bots | `group-knight group-seer` |
| Hub, shops, weekly goals | `hub weekly` |
| Character select, or what gets saved | `unit characters cosmetics` |
| Loadouts, runes, recipes | `builds` |
| Gear stats, enchants, vows | `unit gear-stormcaller gear-knight gear-seer hub weekly` |
| Cairnmoor | `moor` |
| Wispmire's rules, enemies or bosses | `bog bog-moves bog-moves-three hollow hollow-five` and `coop-bog` |
| How a place looks (`scripts/scenery/`, `data/scenery/`) | `scenery-runewick scenery-yard scenery-barrow scenery-bog scenery-hollow`, then take pictures |
| Anything that could make the game slower | `--autotest=perf` before and after (environment-art E25) |
| Settings, controls, tutorial, character looks | `settings controls tutorial cosmetics` |
| Boss models, `tools/blender/{brannoc,morrigh,hrafnkel}.py` | `bosses models dungeon coop-duo` |
| Player models, `tools/blender/heroes.py`, `*_body.py`, `weapons.py`, `figure.py`, `data/weapons/` | `heroes-knight heroes-seer heroes-stormcaller cosmetics models` |
| Anything in `scripts/net/`, or anything friends should see | `coop-duo coop-full coop-boss coop-moor coop-exit coop-slow coop-fetch coop-restart` |
| A boss move that only exists in groups | `group-moves coop-boss` |

## Look at it

Tests can't judge looks. To take pictures of a place (the camera spots are in `tests/scenery_shots.json`; add `--tells` to draw test warnings on the floor):

```
xvfb-run -a godot --path . --rendering-driver opengl3 res://scenes/runewick.tscn -- --autotest=scenery --out=/tmp/pics
```

For bosses and enemies, on a machine without a screen:

```
xvfb-run -a godot --path . --rendering-driver opengl3 res://scenes/saltgrave_barrow.tscn -- --autotest=models
```

## Write a test that can fail

- Unit test: add a `test_...` function to `tests/unit_tests.gd`. It is found by its name.
- Self-playing test: add `tests/autotest_<name>.gd` and one line to the list in `tests/check.sh`. End with `get_tree().quit(1 if _failures > 0 else 0)`.
- Break the feature on purpose once and see the test fail.
- Packs and loot are random. Clear anything random out of the way of what you check.
