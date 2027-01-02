# Start here: taking over Wyrdmark
[Ring Street specialist trial](active/street-specialists.md)


[Two Bell-Wardens and health bar effects](active/storm-heavy.md) • #192 on #191.

[Crowd HUD and weapon impact](active/storm-impact-pack.md) • #191 on #189.

[Stormcaller weapon comparison](active/storm-weapons.md) • stacked on the gear trial in #188.

Written 2026-12-27 by Claude, who built the game with the owner until now. **From here on, ChatGPT (Codex) runs the whole project**, code and art. The owner decided this on 2026-12-27.

## Party night

[Shared integration and group test](active/party-night.md) • [Handoff protocol](protocol.md) • [Sky research](active/sky-vistas.md) • [Class design](../../specs/crew-and-hexes/spec.md)

## Party models

Wreck Captain and Grief Binder share the class builder across previews and network peers. See scripts/models/tidebound.gd. Run bash tests/check.sh tidebound coop-tidebound cosmetics captain binder. Review the default slots and switch back to a saved weapon. The two-process check covers party appearance in Saltgrave, not matchmaking over the internet.

## Lockkeeper trial

LK8 adds trial-only pours, foam, mist and pier variations. Run bash tests/check.sh sluice-flow sluice-weather. The Great Sluice film workflow records a scripted swap, with the boss held still for inspection.

LK7 adds weathering to the trial only. Review the entry, wheel, stairs and gallery with either bank wet. Run bash tests/check.sh sluice-weather lockkeeper lockkeeper-reverse lockkeeper-live salt-senan salt-senan-three salt-art. Sluice views captures eight angles/states on the weathering PR. The first frame hides growth and vein shading but retains the west facing fix.

[Senan, design A](../../specs/lockkeeper/spec.md) has a separate Launch Lockkeeper.cmd. Keep the dungeon and gallery trial distinct until the movement and reach have had a player review. Glassmere entrance and cinematic work belong to the other agent.

## Shared sandbox • December 28

Use [Forge](../../tools/creative/README.md) on chatgpt/sandbox for the playable dungeon editor. Owner wants tested additions available there. Start future integration candidates from the current sandbox, run the full suite including forge-combat, and advance the sandbox only after success. Preserve draft keys, Workshop profile and prior features. No direct main commits. This snapshot combines Glassmere Overlook 2db8e59 with action combat and class gameplay from fb2695f. It excludes the recording workflow and the separate Captain launcher.

## Read in this order

1. [`AGENTS.md`](../../AGENTS.md): who does what, file rules, tools.
2. [Project guidance](../../CLAUDE.md) applies to every helper.
3. This page: where things stand and what comes next.
4. [`design-intent.md`](design-intent.md): what the owner is going for. [`code-map.md`](code-map.md): where things live and how to start each place.
5. [`lessons.md`](lessons.md): traps we already fell into. Read the part you are about to work on.
6. [`docs/decisions.md`](../decisions.md): what the owner has decided. Don't argue these again.
7. The spec of the thing you change, in `specs/<feature>/spec.md`.

Also useful: [`boss-rundown.md`](boss-rundown.md) (all ten bosses, every ability numbered), [`outside-github.md`](outside-github.md) (files that aren't in this repo), and `docs/ASSUMPTIONS.md` (every guess the owner hasn't confirmed).

## Current branch and review path

Inspect local work before changing anything. Fetch both the live sandbox and topic branch. Use the [handoff protocol](protocol.md), [current decisions](../decisions.md) and [reuse guide](../tool-reuse.md). Older release descriptions below are historical. Choose tasks by active assignment.

## How the owner likes to work

- They learn as they go. Use plain words and short sentences, and say what to click or type.
- Put the result first, then the one thing they must decide.
- Show choices with pictures or video, and recommend one.
- Keep working on anything that doesn't need them. **Ask before you merge.** A yes counts for the pull requests it was about, not for later ones.
- The bar is a high-end indie game that impresses the friends they play with.
- Plan by risk. Continue through related tasks and checkpoint progress.

## Historical main snapshot, December 27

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

## Newest additions, and what is still open

Merged on 2026-12-27 together with this page: the balance-scale Barrow Knight (86), health bars over enemies and your own health in the middle (93), and an update of the art list (92).

- **The new Knight is a trial.** Switch it on at the Balance Stone in the Training Yard. The normal Knight hasn't changed. The owner says it is "in a good spot". Spec: `specs/balance-knight/spec.md`.
- **Still open:** [pull request 94](https://github.com/GabeSiggy/Wyrdmark/pull/94), ChatGPT's draft of the Last Ferry entrance. See below. Check GitHub's list first: it may have changed.

## What to do next

**1. The two entrances in Hawmoor** (the owner's first priority). Finish them in high detail, then bring that quality to the rest of the game. Request: `art/requests/hawmoor-entrances.md`. The drafts load by themselves from file names; sizes are in `data/hub/gates/*.tres`.

For the ferry in pull request 94, Claude's remarks:

- It loads, and it fits the pond and the boards. It still needs its close-up surface work.
- Seen from a player's eyes, the surroundings now look weaker than the boat: the pond has a straight, cut-out edge, the water is busy and purple where the design says black, and the ground is bare mud. A soft reedy bank and calm, dark water would help most.
- The tree trunks behind the wall look like stacked blocks. That is ordinary town scenery and can wait.

**2. The rest of the art list**, top to bottom: `art/requests/README.md`. The owner's 17 picks, word for word: `art/proposals/picks.md`.

**3. Danger zones.** The owner wants the red areas on the ground to look styled, "so they dont look like out of place as giant red glowing boxes". They must stay easy to read. See `specs/combat-look/spec.md`.

**4. Stormcaller and Seer: a new way to play both.** Nothing is built yet. Two pages:

- [`specs/class-mechanics/spec.md`](../../specs/class-mechanics/spec.md): what the owner wants, with all their comments word for word, and the open questions.
- [`specs/class-mechanics/ability-ideas.md`](../../specs/class-mechanics/ability-ideas.md): an idea for every ability of both classes. These are Claude's suggestions, and **the owner is still working through them**. Change the page as they comment.

In short:

- **Stormcaller:** water and lightning charges on enemies, 6 at most, and you may spend at any number. Friends see them as debuffs on the enemy's health bar. After a kill, at most 3 come back to you.
- **Seer:** a deer who summons. Abilities grow saplings that walk with her, 5 at most, and a sixth replaces the oldest. She raises flower circles, stones and walls, then breaks or shakes them to set the saplings off. The pebble gun goes.
- **The Seer up close:** only stomps and running charges, because she is a deer. Stomps grow plants and work with what she raised. New animations are needed: rear up and stomp, lower the head and run, leap.

Next step: settle the open questions with the owner, write the second draft, then build a trial for the Training Yard.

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

## Solo Stormcaller comparison

[Ring Street combat trial](active/storm-tempo.md) covers Play Street Watch.cmd
options 7–9, the original and revised kits, and the health-only comparison.

## Stormcaller gear trial

[Weapon and armor comparison](active/storm-gear.md) covers the separate
Stormcaller Gear.cmd launcher. Start here to test the four staves and mixed armor.
