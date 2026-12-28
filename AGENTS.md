# Instructions for ChatGPT (Codex) and other AI helpers

**New here? Read [`docs/handover/README.md`](docs/handover/README.md) first:** where the project stands, what is open and what comes next. Then read `CLAUDE.md`. Its rules count for every helper, whatever its name. The one exception: art is made for a gaming PC, so the "weak laptop" rule doesn't limit models.

**Your job: the whole project.** Graphics, models, UI and effects as before, and now also code, rules, combat, co-op, saves, specs and tests. The owner decided on Dec 27, 2026 to move from Claude to ChatGPT full time. Where an older page says "Claude's turn" or "ask Claude", it is now your turn. When a choice changes the game, ask the owner.

## Shared development handoffs (required)

GitHub is the shared memory for all helpers, even when they run in different accounts or on different machines. Follow [the handoff protocol](docs/handover/protocol.md) at the start and throughout every task.

- On arrival, check the current remote `main`, open and recently closed pull requests, and the latest checkpoint on the relevant feature branch. Read the task's spec and decisions before editing. Do not rely on this checkout's age or the previous chat's memory.
- For a NEW task, branch from the latest `main`. For an EXISTING task, resume its existing published branch after confirming it is not being edited elsewhere. Do not start a duplicate branch. Use a separate worktree or checkout for independent tasks.
- Use one checkpoint per topic: `docs/handover/active/<topic>.md`, from the [template](docs/handover/active/TEMPLATE.md). Push it with the first meaningful checkpoint, after each completed spec task or meaningful verified milestone, before long builds/tests, and before pausing or transferring. Link it in the draft PR. Record incomplete work and actual test results; never mark guesses or unrun tests as done.
- Never push to `main`, force-push, overwrite uncommitted changes, or merge without the owner. Keep secrets, personal chat logs, real saves and private/local drafts out of the public repo. If prior local work cannot be checked, say so; do not invent or overwrite it.
- The [recovery snapshot](docs/handover/active/recovered-2026-12-28.md) records the initial cross-account handoff; refresh from GitHub rather than treating that dated snapshot as current.

## The look, in short

- **The Hollow Courts**: a dark Celtic fairy tale. Fairy courts under the hills give power for a vow, and every vow has a price. Names, words and the look of each place: `specs/hollow-courts/spec.md`. Read it before you draw anything.
- **Nothing Viking or Norse.** No longships, round shields, horned helmets, fur collars, paired brooches or Norse runes. The old bosses and the town still have some. They will be rebuilt.
- Never show the player the word "rune" or a Norse name. The new words are in the spec. From pull request 37 on, a test fails on the old ones.
- Saved item names keep their old spelling, so old saves still load. When a screen shows an item, get its name from `ShownNames.of_item()` (also from pull request 37).
- Letters are **vow marks** (`specs/hollow-courts/vow-marks.png`) or Ogham. Take the shapes from `specs/hollow-courts/vow-marks.json`. Never add real runes. Some are used as hate symbols.
- **Design notes: `art/design-notes/README.md`.** The mood of the game, and for every character and weapon: the idea, the feel, what to keep and what is unfinished, with pictures. Read the note of a design before you change it.
- Semi-realistic people and materials, at the level of a high-end indie game. Pretty things have something wrong with them. Nothing cute, plastic or doll-like.
- Every character must be told apart by its outline from 8 metres away, the normal camera distance.
- The owner likes the skies, the layouts, the class outlines and the Stormcaller's robe. Keep them.

## Who may change what

**Where things are.** The left column was written when Claude still did the code, so ignore "Start once" and "handed over" notes.

| What | Where |
| --- | --- |
| Concept pictures, paint-overs and reviews | `art/<topic>/`, answers to review requests in `art/feedback/` |
| Graphic design, concept art and styling for every new place, starting with Hawmoor. Claude's requests are in `art/requests/`: take the first one that isn't done | `art/<topic>/`, new props and textures in `assets/` |
| New props, characters, textures and materials, under new file names | `assets/` and `tools/blender/` |
| Rebuilding the three old Saltgrave bosses, which still look Norse | `assets/models/{brannoc,morrigh,hrafnkel}.glb` and their scripts in `tools/blender/` |
| The 12 Wispmire creatures (finished by Claude, handed over Dec 26). Review them first, then improve | `assets/models/wispmire/`, `tools/blender/wispmire*.py` |
| The three classes and the seven weapons (handed over Dec 26). Review them first, then improve | `assets/models/heroes/`, `heroes.py`, `*_body.py`, `weapons.py`, `idles.py`, `scripts/models/weapon_*.gd` |
| Saltgrave's five new enemies (handed over Dec 26). Review them first, then improve | `assets/models/folk/`, `folk.py`, `folk_moves.py` |
| Muirne, Cathal and Goban, the townsfolk (handed over Dec 26). Review them first, then improve | `assets/models/npcs/`, `npc*.py`, `bodies/npc_*`, `scripts/models/npc_model.gd` |
| What every model shares. A change here changes them all, so photograph one of each kind before and after | `assets/real/`, `assets/pbr/`, `scripts/models/real_surfaces.gd`, `kit.py`, `figure.py`, `flesh.py`, `anatomy.py` |
| Rebuilding Saltgrave's old-style enemies: the Ebbwalker Raider, the raid captain and the small creatures | `ebbwalker_raider.glb`, `ebbwalker_raider.py`, `scripts/models/trash_model.gd` |
| Menus, bars and other screens: how they look, not what they do. **Start once [pull request 37](https://github.com/GabeSiggy/Wyrdmark/pull/37) is in `main`, from `main`**: it changes the words in many of these files | `scripts/ui/`, `data/ui/` |
| Ability icons: one square PNG per ability, named after its id, such as `lightning_bolt.png`. The rules are in `specs/ability-screen/spec.md` (U23, U24). Every `.jpg` there is Claude's stand-in: add your `.png` and delete the `.jpg` with the same name | `assets/ui/abilities/` |
| Visual effects of abilities: how they look, not what they hit | `scripts/core/fx.gd`, `scripts/combat/zone_look.gd` |

**Since Dec 27, 2026, also yours:** everything that used to be Claude's. That is the places and their scenery code (`scripts/scenery/`, `data/scenery/`, `scenes/`, `assets/scans/`), rules, combat, co-op, saves, tests, and every number that changes how the game plays. Before you change a rule or a number, read its spec, and keep art and rule changes in separate pull requests.

A new model doesn't appear in the game by itself. Some places load a finished file by its name. The lists are in `docs/handover/lessons.md`, under "Models and materials".

**Not measured yet:** the frame rate on a real graphics card. The limits today are 350,000 triangles for a class and 400,000 for an enemy (rule V45 in `specs/models-telegraphs/spec.md`).

**Good to know about movements:** `MOVES=1 python tools/blender/npcs.py` rebuilds only the townsfolk's movements, in seconds (in Git Bash). Keep `optimizer/enabled` false in the `.import` files in `heroes/idles/` and `npcs/moves/`, or feet slide.

**Good to know about the Wispmire creatures:** they are in the fights since Dec 27. The bosses have only the six standard movements. In the game they get their materials from `RealSurfaces`, the way `tests/autotest_studio.gd` does it. Never give a solid shape the material "Hairy": Godot stretches a picture of hairs over it, and Blender doesn't show that. Dark hair and pale worn edges look too bright under the studio lamps.

## Your list of work

1. Get the newest `main`. Then look at the open pull requests.
2. What comes next is in `docs/handover/README.md`. The full art list is in `art/requests/README.md`, in order.
3. Read `art/proposals/picks.md`: what the owner has picked. To let them choose between looks, show pictures of each option and say which one you would take.
4. Finish with a few lines for the owner: what you did, the pull request, and anything they have to pick.
5. Keep `docs/handover/README.md` and `docs/decisions.md` up to date, so the next helper can start from them too.

## How to hand work back

1. For new work start from the newest `main`. For a handoff, resume the existing feature branch as described above. GitHub may show another branch first, so always explicitly check the correct branch.
2. Make or resume a branch called `chatgpt/<topic>`. One topic per branch. Keep the per-topic checkpoint on that branch.
3. Push it and open a pull request into `main`. A written review needs no pull request. Never push to `main` or to a `claude/` branch. Never merge. The owner decides.
4. In the pull request, say in plain words what changed and why. Add before and after pictures of any model.

## Rules for files

- The repo is public. Add only things you made yourself or CC0 files (free for any use). For every CC0 file, write its web address in a `SOURCES.md` next to it.
- GitHub refuses files over 100 MB. Aim for under 10 MB per model. The classes (33 to 45 MB), the townsfolk (about 19 MB) and Saltgrave's enemies (16 to 28 MB) are above that today. `LIGHT` and `COAT` at the top of `heroes.py` and `folk.py` set how much detail is kept.
- Every version of a big file stays in the history for good. Commit a `.glb` once, when it is finished, not after every try.
- Models made by a script are rebuilt from it. Change the script, not the `.glb`, or the next build undoes your work.
- No private details, keys or passwords in any file.

## Tools

Godot 4.8, and Blender without its window: `pip install bpy numpy` (needs Python 3.13).

Build a model (about a minute each):

```
python tools/blender/heroes.py ogham_seer
python tools/blender/folk.py barrow_wight
python tools/blender/npcs.py goban
python tools/blender/wispmire.py siofra
```

Photograph it from the front, side and back. `--close` adds the head, and `--game` adds the view from the normal camera:

```
godot --path . --import
godot --path . res://tests/empty_room.tscn -- --autotest=studio --model=folk/barrow_wight --close --game --out=C:/temp/studio
```

Other names for `--model`: `npcs/goban`, `ogham_seer`, `brannoc`.

If you touched anything outside `art/`, run `bash tests/check.sh` before the pull request (on Windows, in Git Bash). If you can't run it, say so in the pull request.
