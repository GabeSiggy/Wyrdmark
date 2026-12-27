# Start here: taking over Wyrdmark

Written 2026-12-27 by Claude, who built the game with the owner until now. **From here on, ChatGPT (Codex) runs the whole project**, code and art. The owner decided this on 2026-12-27.

## Read in this order

1. [`AGENTS.md`](../../AGENTS.md): who does what, file rules, tools.
2. [`CLAUDE.md`](../../CLAUDE.md): the rules of the project. They count for every helper, despite the name. One line is out of date: art is made for a gaming PC, not for a weak laptop.
3. This page: where things stand and what comes next.
4. [`design-intent.md`](design-intent.md): what the owner is going for. [`code-map.md`](code-map.md): where things live and how to start each place.
5. [`lessons.md`](lessons.md): traps we already fell into. Read the part you are about to work on.
6. [`docs/decisions.md`](../decisions.md): what the owner has decided. Don't argue these again.
7. The spec of the thing you change, in `specs/<feature>/spec.md`.

Also useful: [`boss-rundown.md`](boss-rundown.md) (all ten bosses, every ability numbered), [`outside-github.md`](outside-github.md) (files that aren't in this repo), and `docs/ASSUMPTIONS.md` (every guess the owner hasn't confirmed).

## Always work from `main`

GitHub still shows an old branch, `claude/project-thread-bs7b8b`, as the default. A plain clone or ZIP gives a very old game. Until the owner changes it (GitHub, Settings, General, Default branch, pick `main`), run `git checkout main` after cloning.

## How the owner likes to work

- They learn as they go. Use plain words and short sentences, and say what to click or type.
- Put the result first, then the one thing they must decide.
- Show choices with pictures or video, and recommend one.
- Keep working on anything that doesn't need them. **Ask before you merge.** A yes counts for the pull requests it was about, not for later ones.
- The bar is a high-end indie game that impresses the friends they play with.
- Plan first: a spec, then the code, one task at a time.

## What the game has today (in `main`)

| Part | State | Spec |
| --- | --- | --- |
| Three classes, about 32 abilities each, any ability on any key | Works. A new direction is coming, see below | `classes-combat`, `ability-screen`, `spenders`, `class-mechanics` |
| Hawmoor (town), Training Yard | Works. The two dungeon entrances are being redone | `hub-town`, `hollow-courts` |
| The Salt Court: big drowned city, 7 bosses, 6 starts | Playable from start to end with rough shapes. No loot yet for the four new bosses | `salt-court` |
| Old Saltgrave Barrow: the first, straight dungeon, 3 bosses | Works, with loot and difficulty Marks | `saltgrave-barrow`, `mark-ladder` |
| Wispmire Hollow: second dungeon, 9 enemy kinds, 3 bosses | Works. No feats or loot of its own yet | `wispmire-hollow` |
| Cairnmoor: small open zone with events | Works. Scenery is a first look | `cairnmoor` |
| Gear, enchants, vows (called runes in code), recipes, weekly goals | Works | `gearing`, `build-discovery`, `weekly-progression` |
| Online for 1 to 5 friends, also through Steam | Works between two real PCs. Five players only tested on one computer | `online-coop` |
| Characters, saves, looks, settings, controller | Works. Never tried on a real controller | `character-select`, `save-files`, `cosmetics`, `settings-onboarding` |

**The baseline is the version with the sunken city** (the Salt Court), the owner said on 2026-12-27. It is in `main`. Build on it, and don't go back to an older layout. Old Saltgrave Barrow stays until the city has loot for every boss and difficulty Marks of its own.

## Open pull requests, all waiting for the owner

| | What it is | Advice |
| --- | --- | --- |
| [86](https://github.com/GabeSiggy/Wyrdmark/pull/86) | The balance-scale Barrow Knight, a trial you switch on in the Training Yard. The owner says the Knight is "in a good spot" and asked only for a better feel when building and spending, which is in it | Merge. The normal Knight doesn't change |
| [93](https://github.com/GabeSiggy/Wyrdmark/pull/93) | Health bars over enemies, your own health in the middle. The owner asked for both | Merge |
| [92](https://github.com/GabeSiggy/Wyrdmark/pull/92) | An update of the art list | Its changes are also in the hand-over pull request, so it closes by itself when that one is merged |
| [94](https://github.com/GabeSiggy/Wyrdmark/pull/94) | ChatGPT's draft of the Last Ferry entrance | Not finished. See below |

Check the list on GitHub first: it may have changed since.

## What to do next

**1. The two entrances in Hawmoor** (the owner's first priority). Finish them in high detail, then bring that quality to the rest of the game. Request: `art/requests/hawmoor-entrances.md`. The drafts load by themselves from file names; sizes are in `data/hub/gates/*.tres`.

For the ferry in pull request 94, Claude's remarks:

- It loads, and it fits the pond and the boards. It still needs its close-up surface work.
- Seen from a player's eyes, the surroundings now look weaker than the boat: the pond has a straight, cut-out edge, the water is busy and purple where the design says black, and the ground is bare mud. A soft reedy bank and calm, dark water would help most.
- The tree trunks behind the wall look like stacked blocks. That is ordinary town scenery and can wait.

**2. The rest of the art list**, top to bottom: `art/requests/README.md`. The owner's 17 picks, word for word: `art/proposals/picks.md`.

**3. Danger zones.** The owner wants the red areas on the ground to look styled, "so they dont look like out of place as giant red glowing boxes". They must stay easy to read. See `specs/combat-look/spec.md`.

**4. Stormcaller and Seer.** Settle the open questions with the owner, then build a trial: [`specs/class-mechanics/spec.md`](../../specs/class-mechanics/spec.md). Nothing is built yet.

**5. Later, already agreed or planned**

- Salt Court: loot for the four new bosses and difficulty Marks first, because it is the baseline. Then boss tokens, leaving early, the fence, hidden merchants, short films at the start. Plan: `specs/salt-court/spec.md`.
- Wispmire: feats, items and enchants, and fire that burns the fog away (WT2 and WT9 in its spec).
- If the Knight trial is kept: replace the old Knight for real, including tutorial, bots, build codes and identity card.
- `docs/ideas.md`: liked, not planned. The owner asked to be reminded about brainstorming 200 or more rare vow effects once the classes are settled.

**Waiting for the owner's answer**

- Which hit look stays, B (one flash) or C (each magic its own)? Try both at the Hit Trial in the Training Yard. Then remove the other one (task CT5 in `specs/combat-look/spec.md`).
- Is the big city's difficulty right for groups? Never measured with real people.
- A Steam page of its own costs 100 dollars once, plus paperwork. Until then the game borrows Valve's test id 480.

**Never measured:** the frame rate on a real graphics card. Ask the owner for the number: Esc, Settings, General, Show frame rate.

## How to check your work

1. `godot --path . --import` once after getting new files.
2. `bash tests/check.sh` must end with `ALL PASSED` before a pull request (on Windows, in Git Bash). GitHub runs the same file.
3. `.claude/skills/verify-wyrdmark/SKILL.md` explains the self-playing tests and how to take pictures. It is plain text, so any helper can follow it.
4. If friends' games would no longer understand each other, raise `Net.VERSION`. `main` is at 21 (`scripts/net/net.gd`).

## Making a copy for friends

Steps, size limits and traps: "Windows copies" in [`lessons.md`](lessons.md). The script and the text for friends are in [`files/`](files/).
