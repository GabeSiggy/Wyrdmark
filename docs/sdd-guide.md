> Copied from the Claude Doc https://claude.ai/artifact/FMvxhXim6eb35UDY6TjFvG on 2026-12-16. From now on this file in the repo is the source of truth: change it here (or in a pull request) and code follows it.

> Historical reference. Use the [current direction](decisions.md) for combat, roster and workflow. Older examples do not impose party roles or stop work after one task.

# Spec Driven Development for our MMO: a beginner's guide

Dec 15, 2026 · Gabriel Sigman

## What Spec Driven Development is

Spec Driven Development (SDD) means you write down what a feature should do, and how, before anyone (you or an AI) writes code. The spec becomes the source of truth, and the code is built from it and checked against it.

With AI coding tools this matters more than ever. If you type "add a party system" into a chat, the AI guesses hundreds of details for you, such as max party size, what happens when the leader logs off, and whether loot is shared. A spec makes those choices yours, in writing, so every AI session builds the same game.

SDD usually runs in four steps:

1. **Requirements**: what the feature does, from the player's point of view. Written as user stories and testable acceptance criteria.
2. **Design**: how it will work technically. Data, messages between client and server, states, edge cases.
3. **Tasks**: the design broken into small, ordered steps that each can be built and tested on its own.
4. **Implement and verify**: the AI (or you) builds one task at a time, and you check each one against the acceptance criteria.

You review and approve at the end of each step. That review is where you learn the most, because it forces the decisions a quick prompt skips.

**Why it fits an MMO**: MMOs are full of systems that touch each other (parties feed into dungeons, loot, chat, quests, and combat). Specs keep those connections written down, so a later feature does not quietly break an earlier one.

## Current tools and workflows

For a beginner, start with plain markdown spec files plus Claude Code, then try GitHub Spec Kit once you know what the phases feel like. Most tools share the same shape: requirements, then design or plan, then tasks, then implement.

| Tool | Made by | How it works | Good for us? |
| --- | --- | --- | --- |
| [Kiro](https://www.martinfowler.com/articles/exploring-gen-ai/sdd-3-tools.html) | AWS | An AI code editor. Each feature gets `requirements.md`, `design.md` and `tasks.md`. Long-lived project notes live in "steering" files (`product.md`, `tech.md`, `structure.md`). | Yes. The clearest example of the 3-file pattern this guide uses. |
| [GitHub Spec Kit](https://blog.github.com/ai-and-ml/generative-ai/spec-driven-development-with-ai-get-started-with-a-new-open-source-toolkit/) | GitHub | Open-source command-line tool. A "constitution" file holds rules for every change, then slash commands run Specify, Plan, Tasks, Implement. Works with Claude Code, Copilot and Gemini CLI. | Yes, as a second step. Heavier: one spec can produce many files. |
| [Claude Code](https://www.marktechpost.com/2026/05/08/9-best-ai-tools-for-spec-driven-development-in-2026-kiro-bmad-gsd-and-more-compare/) | Anthropic | AI coding agent in the terminal, desktop and web. No built-in phases; `CLAUDE.md` holds project rules, and you point it at your spec files. Plan mode lets you approve a plan before code. | Yes. Simplest way to start, and it runs Spec Kit too. |
| [BMAD-METHOD](https://www.marktechpost.com/2026/05/08/9-best-ai-tools-for-spec-driven-development-in-2026-kiro-bmad-gsd-and-more-compare/) | Open source (MIT) | 12+ role agents (product manager, architect, developer, QA) hand files to each other. | Later. Fun to learn, but a lot of ceremony for a solo hobby project. |
| [OpenSpec](https://www.marktechpost.com/2026/05/08/9-best-ai-tools-for-spec-driven-development-in-2026-kiro-bmad-gsd-and-more-compare/) | Fission-AI (open source) | Each change is a proposal with ADDED, MODIFIED and REMOVED sections against existing specs. | Later, once the game has code and specs to change. |
| [Cursor](https://www.marktechpost.com/2026/05/08/9-best-ai-tools-for-spec-driven-development-in-2026-kiro-bmad-gsd-and-more-compare/) | Anysphere | AI code editor. Plan Mode drafts a plan for approval; rules live in `.cursor/rules/`. | Optional. Similar to Claude Code's plan mode. |
| [Tessl](https://www.martinfowler.com/articles/exploring-gen-ai/sdd-3-tools.html) | Tessl | Aims for specs that stay mapped one-to-one to code files, even regenerating code from specs. | Not yet. Most experimental of the group. |

**Three levels of SDD** ([Martin Fowler's site](https://www.martinfowler.com/articles/exploring-gen-ai/sdd-3-tools.html)):

- **Spec-first**: write a spec, build from it, move on. This is where to start.
- **Spec-anchored**: keep the spec and update it whenever the feature changes. This is the goal for our core MMO systems.
- **Spec-as-source**: humans only edit specs and never touch code. Experimental; skip for now.

**Honest caveats** from the same article: specs can be overkill for tiny changes (one tool turned a small bug into 16 acceptance criteria), long specs are tiring to review, and AI agents still sometimes ignore parts of a spec. The fix is to keep specs short and to size them to the feature.

*Guesses to check*: Spec Kit's exact slash command names have changed between versions (the original post lists `/specify`, `/plan`, `/tasks`; newer releases may prefix them). Check the repo's README when you install it. Pricing for Kiro and Cursor changes often, so I left it out.

## Example step 1: party system requirements

This is what `specs/party-system/requirements.md` would hold. It describes only what players experience, never code. Items marked **\[Guess\]** are my assumptions; the open questions at the end ask you to confirm them.

**Base game**: [Fellowship](https://www.icy-veins.com/fellowship/news/fellowship-beginner-guide-everything-you-need-to-know/) is the foundation. There, a run is a team of 4 (1 tank, 1 healer, 2 DPS) that forms in a hub (the Stronghold) and enters an instanced dungeon together. Ideas borrowed from other games are labeled so you can see where each came from.

**Goal**: Let 4 friends form a party in the hub, pick roles, and enter a dungeon together with as little friction as possible.

**Out of scope for v1**: a matchmaking queue (Fellowship's Quickplay), groups larger than 4, loot rules, and dungeon timers.

### User stories

- **R1 Invite**: As a player in the hub, I want to invite a friend who is online, so we can run dungeons together.
- **R2 Accept or decline**: As a player, I want to accept or decline an invite, so I control who I group with.
- **R3 Pick a role**: As a party member, I want to pick tank, healer or DPS, so the party knows its makeup. *(Fellowship)*
- **R4 See my party**: As a party member, I want to see each member's name, class, role, health and ready state.
- **R5 Ready check**: As the leader, I want to run a ready check before entering a dungeon. *(WoW)*
- **R6 Enter together**: As the leader, I want to start a dungeon and have the whole party moved into the same instance. *(Fellowship)*
- **R7 Leader tools**: As the leader, I want to kick members and pass leadership.
- **R8 Party chat**: As a party member, I want a party-only chat channel.
- **R9 Disconnects**: As a party member, if I disconnect mid-dungeon, I want to rejoin the same run.

### Acceptance criteria (GIVEN / WHEN / THEN)

Each criterion is a testable statement. These cover R1, R3, R6 and R9; the rest follow the same pattern.

- **R1.1** GIVEN I am in the hub and my party has fewer than 4 members, WHEN I invite an online player who is not in a party, THEN they see an invite with my name and class.
- **R1.2** GIVEN my party has 4 members, WHEN I try to invite someone, THEN I see "Your party is full" and no invite is sent.
- **R1.3** GIVEN an invite is pending, WHEN 60 seconds pass with no answer, THEN it expires and I am told. **\[Guess: 60 seconds\]**
- **R3.1** GIVEN I join a party, WHEN I have not picked a role, THEN my role defaults to my class's last-used role. **\[Guess\]**
- **R3.2** GIVEN the party already has a tank, WHEN a second member picks tank, THEN they see a warning but the pick is allowed. **\[Guess: warn, don't block, so friends can play odd comps\]**
- **R6.1** GIVEN all members are online, in the hub and passed the ready check, WHEN the leader picks a dungeon and confirms, THEN all 4 load into the same dungeon instance.
- **R6.2** GIVEN the party has fewer than 4 members, WHEN the leader starts a dungeon, THEN they are asked to confirm starting short-handed. **\[Guess: allowed, harder for small groups\]**
- **R9.1** GIVEN I am in a dungeon run, WHEN I disconnect, THEN my party sees me as "Offline" and I stay in the party for 5 minutes. **\[Guess: 5 minutes\]**
- **R9.2** GIVEN I reconnect within that time, WHEN I log in, THEN I am placed back in the same run at the last campfire. *(Fellowship campfires are respawn points)*
- **R9.3** GIVEN the leader is offline for 30 seconds, WHEN others are online, THEN leadership passes to the member who joined earliest. **\[Guess\]**

**Tip**: notice how many decisions were hiding in "add a party system". Writing the GIVEN/WHEN/THEN lines is what surfaces them.

## Example step 2: party system design

This is `specs/party-system/design.md`. It answers *how* the requirements will work. The engine and language aren't chosen yet, so this design stays engine-neutral. **\[Guess: a server-authoritative setup, where the server owns all party state and clients only display it. That is standard for online games and prevents cheating.\]**

### Data

| Thing | Fields | Notes |
| --- | --- | --- |
| Party | id, leaderId, members (max 4), state | Lives only on the server, in memory for v1. |
| PartyMember | playerId, name, class, role, isReady, isOnline, joinedAt, offlineSince | `joinedAt` decides who gets leader next (R9.3). |
| Invite | id, fromPlayerId, toPlayerId, partyId, expiresAt | Deleted on accept, decline or expiry (R1.3). |

### Party states

A party is always in exactly one state, which keeps the rules simple:

1. **Forming** (in the hub): invites, role picks and kicks are allowed.
2. **ReadyCheck**: the leader asked "ready?"; each member answers within 30 seconds **\[Guess\]**. Any "no" or timeout returns to Forming.
3. **InDungeon**: invites are blocked **\[Guess\]**; disconnect and rejoin rules apply (R9).
4. **Disbanded**: the last member left; the server deletes the party.

### Messages between client and server

| Client sends | Server replies or broadcasts |
| --- | --- |
| `invite(targetId)` | `inviteReceived` to target, or an error such as `PARTY_FULL` |
| `respondInvite(inviteId, accept)` | `partyUpdated` to all members |
| `setRole(role)` | `partyUpdated`, plus a `roleWarning` if the role is doubled |
| `startReadyCheck()` / `answerReady(yes)` | `readyCheckUpdated`, then `readyCheckDone` |
| `startDungeon(dungeonId)` | `dungeonLoading` with the instance id for all 4 |
| `kick(playerId)` / `promote(playerId)` / `leave()` | `partyUpdated` |
| `partyChat(text)` | `partyChatMessage` to all members |

### Edge cases the design must handle

- Two players invite each other at the same moment: the server processes one first and the second gets `ALREADY_IN_PARTY`.
- The leader leaves during a ready check: the check is cancelled and leadership passes on.
- A kicked player is mid-dungeon: they are sent back to the hub. **\[Guess\]**

### How we'll test it

Each acceptance criterion from step 1 becomes at least one automated test on the server code, for example "R1.2: inviting into a full party returns PARTY\_FULL". This link from requirement to test is the heart of SDD.

## Example step 3: party system tasks

This is `specs/party-system/tasks.md`. Each task is small enough for one AI session, lists the requirements it covers, and ends with tests passing. You hand the AI one task at a time, review it, then tick it off.

- [ ] **T1 Party data and states**: create Party, PartyMember and Invite, and the four states. Tests: a party never holds more than 4 members. *(R1.2)*
- [ ] **T2 Invites**: send, accept, decline, expire after 60 s, and the error codes. *(R1, R2)*
- [ ] **T3 Roles**: set role, default role, doubled-role warning. *(R3)*
- [ ] **T4 Leader tools and leaving**: kick, promote, leave, disband when empty. *(R7)*
- [ ] **T5 Ready check**: start, answer, 30 s timeout, cancel if the leader leaves. *(R5)*
- [ ] **T6 Enter dungeon together**: one instance id for the whole party, short-handed confirm. *(R6)*
- [ ] **T7 Disconnects**: offline flag, 5-minute grace, leader handoff, rejoin at last campfire. *(R9)*
- [ ] **T8 Party chat**. *(R8)*
- [ ] **T9 Party frame UI**: show name, class, role, health and ready state; invite popup. *(R1, R4)*

### How a task runs with an AI agent

1. Open Claude Code (or your tool of choice) in the repo.
2. Prompt: "Read `specs/party-system/requirements.md`, `design.md` and `tasks.md`. Implement T2 only. Write tests for each acceptance criterion it lists, run them, and stop."
3. Review the code and the tests. Do the tests match the GIVEN/WHEN/THEN lines?
4. If something in the spec was wrong, fix the spec first, then the code. That habit is what keeps the spec trustworthy (spec-anchored).
5. Tick the task and move to the next one.

## Sorting big ideas into specs: the gearing example

A big idea like your gearing system isn't one spec. It splits into layers, and each layer holds a different kind of thing. Here is where each part of your gearing idea would go.

Two swaps from Fellowship anchor it: **runes** (carved into gear) replace Fellowship's gems, and **enchanting** replaces Fellowship's item set bonuses.

| Layer | What goes here | Your gearing ideas that belong here |
| --- | --- | --- |
| **Vision and pillars** (`docs/vision.md` or the constitution) | Why the game exists and rules every feature must respect. Rarely changes. | "Class-based with tank, healer and DPS comps." "Every dungeon gives every class a reason to run it." "Gearing stays engaging through random rolls." |
| **System overview** (`specs/gearing/overview.md`) | The map of one big system: its parts, how they connect, and what's in or out. | Gear drops, item stats and rolls, salvaging, enchanting (with its set bonuses), runes, polishing to clear runes. |
| **Feature specs** (one folder each: requirements, design, tasks) | One buildable piece, written the way the party system was. | `loot-tables`, `item-stats`, `salvage`, `enchanting`, `runes` |
| **Tuning data** (`data/*.json` or spreadsheets) | Numbers that designers tweak often. Specs say "this number exists", data says what it is. | Drop rates, stat weights, "+100 health", "40 to 80 health", "3% to 6% health per crit". |
| **Decision log** (`docs/decisions/`) | Short notes on choices and why, so you don't reargue them. | "Runes replace Fellowship gems." "Enchant set bonuses replace Fellowship item set bonuses, so bonuses come from enchants, not gear." "Max 2 runes per piece; merging them maxes the piece out." |
| **Backlog** (`docs/ideas.md`) | Ideas you like but aren't building yet. | Anything beyond v1. |

### Build order

Systems depend on each other, so their specs are built in this order:

1. **Item stats and rolls**: items exist, with base stats and random bonus stats by weight. Everything else needs this.
2. **Loot tables**: dungeons, bosses and trash drop specific items, including each dungeon's chase item.
3. **Salvage**: break gear into dust, shards and the like.
4. **Enchanting**: spend materials to enchant any slot; recipes come from boss drops, rare trash drops or vendors. Enchant set bonuses are part of this spec, since they replace gear set bonuses.
5. **Runes**: carve runes into gear, merge two into one, and polish to clear.

### One idea, split across layers: rune merging

Your rune rules show the split well. Each sentence lands in a different file:

**Rune types**: one rune for every stat, one for every damage element, and later one per weapon type. The merge results are a **secret recipe**: players discover them by experimenting, not from a list.

That "secret" part shows another SDD lesson. The *rule* that recipes are hidden is a requirement, but the *recipes themselves* are tuning data that players never see in full. The spec can also flag scale: 20 rune types already make 210 possible pairs. **\[Guess: the design uses general merge rules, plus hand-made special recipes for the best combos, so you don't have to write 210 rows by hand.\]**

- **Requirement** (what the player sees): "GIVEN a gear piece with one rune, WHEN I carve a second rune, THEN both merge into one combined rune with mixed stats and a drawback, and I see the result before confirming."
- **Requirement**: "GIVEN a piece holding a merged rune, WHEN I try to carve another, THEN I am told the piece is maxed out until it is polished."
- **Requirement**: "WHEN I polish a gear piece, THEN all its runes are cleared and I can carve again." Polishing is the only way to clear runes: a runed piece keeps its runes when unequipped, in bags or in the bank.
- **Design** (how it works): merges come from a fixed table keyed by the two rune types, so there are never infinite possibilities. Each entry lists stat ranges and a drawback; the server rolls inside the ranges. A piece tracks its rune state: empty, one rune, or merged (maxed).
- **Tuning data**: the actual table row, e.g. Health + Mana gives 40 to 80 health, 90 to 210 mana, and crits cost 3% to 6% of max health. Polish materials come from two sources, boss drops and a material merchant (a requirement); the drop rate and merchant price are tuning data.
- **Requirement**: "GIVEN I have never made a combination, WHEN I open my rune book, THEN that recipe shows as unknown. Once I preview or carve it, it is recorded." **\[Guess: a rune book that tracks discoveries\]**

**The rule of thumb**: if changing it would change the code, it goes in the spec. If it's just a number you'll tweak after playtesting, it goes in data.

## Open questions and next steps

Your answers turn the **\[Guess\]** items into real decisions. Answer in a comment or in the thread, and I'll update the spec.

- [ ] Is 4 players with 1 tank, 1 healer and 2 DPS right, like Fellowship? Or do you want 5 for WoW-style groups?
- [ ] Should doubled roles be warned (my guess) or blocked?
- [ ] Can a party start a dungeon with fewer than 4 players?
- [ ] Is the base game hub-plus-dungeons like Fellowship, or do you want an open world too (GW2, WoW, AQ3D)? This changes the party design a lot.
- [ ] Do you want a matchmaking queue like Quickplay in v1, or friends-only first?
- [ ] Have you picked an engine (for example Unity, Unreal or Godot)? The design and task wording change once you do.
- [ ] Timers: are 60 s invites, 30 s ready checks and a 5-minute disconnect grace OK?

**Suggested next steps**

1. Answer the questions above, then I'll finalize these three files.
2. Write a short "constitution" or `CLAUDE.md` for the whole game: engine, coding rules, and the Fellowship-first design pillars.
3. Create a GitHub repo with a `specs/` folder and build T1 with Claude Code, so you see the full loop once.

## Sources

- [Understanding Spec-Driven Development: Kiro, spec-kit, and Tessl](https://www.martinfowler.com/articles/exploring-gen-ai/sdd-3-tools.html) (Martin Fowler's site)
- [9 Best AI Tools for Spec-Driven Development in 2026](https://www.marktechpost.com/2026/05/08/9-best-ai-tools-for-spec-driven-development-in-2026-kiro-bmad-gsd-and-more-compare/) (MarkTechPost, May 2026)
- [Spec-driven development with AI: Spec Kit](https://blog.github.com/ai-and-ml/generative-ai/spec-driven-development-with-ai-get-started-with-a-new-open-source-toolkit/) (GitHub Blog)
- [Fellowship Beginner Guide](https://www.icy-veins.com/fellowship/news/fellowship-beginner-guide-everything-you-need-to-know/) (Icy Veins)
