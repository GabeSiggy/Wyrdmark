> Copied from the Claude Doc https://claude.ai/artifact/KLFfmvGmuVcWjvbZhswgpE on 2026-12-16. From now on this file in the repo is the source of truth: change it here (or in a pull request) and code follows it.

> Historical reference. Use the [current direction](decisions.md) for combat, roster and workflow. Older examples do not impose party roles or stop work after one task.

# Wyrdmark: game vision spec v0.1

Dec 15, 2026 · Gabriel Sigman

## How to read this spec

This is the top layer of a Spec Driven Development stack: it says what the game is and why, never how it is built. Later specs (combat system, classes, world, netcode) must trace back to a pillar here, and anything that fights a pillar gets cut or the pillar gets changed on purpose.

- **\[GUESS\]** marks a call made without Gabriel's input. Each one is a question in disguise: confirm it, change it, or delete it.
- **Inspired by** lines name which of the six games a pillar borrows from: Fellowship, Guild Wars 2 (GW2), WoW Retail, WoW Classic/Forever, AdventureQuest Worlds (AQW), AdventureQuest 3D (AQ3D) and Wizard101 (W101).
- Version 0.1 is a draft for argument, not a decision record.

## Foundation: Fellowship

Fellowship is the base game. Its structure (4-player trinity dungeons, swappable pre-made heroes, a hub, gear-driven scaling difficulty) is the starting point, and the other five games add layers on top that Gabriel then reworks into his own versions.

| Fellowship system (as of Early Access Season 3) | Keep as the base | Layer from the other games |
| --- | --- | --- |
| 4-player party: 1 tank, 1 healer, 2 DPS; an Odd-Comp mode allows any mix | Yes | WoW Retail hybrid classes so the crew always has a healer |
| Pre-designed heroes, swapped between runs; no character creation | **No: classes instead** | WoW-style classes with an optimal rotation to master; AQW and GW2 wardrobes |
| Hotbar abilities, cast bars, interrupts, a marker for calling targets | Yes | GW2 ground telegraphs and dodges |
| Short 1-boss Adventures (about 12 min) and 3-boss Capstone dungeons (about 30 min) | Yes | WoW Classic/Forever raids for the whole crew |
| Difficulty leagues with +1 to +4 tiers, then unlimited Eternal scaling | Yes | WoW Retail weekly vault and rotating affixes |
| No hero levels; power from item level, gems, tempering, talents (14 points, free respec) | Partly: gems and set bonuses are replaced | Runes replace gems; enchanting replaces item set bonuses (see Gearing) |
| Stronghold hub; Adventure mode open zone for up to 4 with quests and boss events | Yes, expanded | GW2 dynamic events, W101 housing, AQW town life |

Source: [Icy Veins Fellowship beginner guide](https://www.icy-veins.com/fellowship/news/fellowship-beginner-guide-everything-you-need-to-know/), [PC Gamer](https://www.pcgamer.com/games/rpg/fellowship-recreates-the-thrill-of-mmo-dungeons-without-the-mmo-and-im-scared-of-what-it-will-do-to-my-free-time). The rest of this spec should read as "Fellowship, plus".

## Core fantasy

**Pitch \[GUESS\]:** A hand-made fantasy world small enough for one friend group to call home, where every evening ends with a dungeon run worth bragging about.

The feeling we want, in order of priority:

1. **Our crew against the world.** The group is the main character. Wins feel shared, not solo. Inspired by Fellowship and WoW Classic/Forever dungeon nights.
2. **Mastery that shows.** A good player plays visibly better, through rotation, positioning and reacting to mechanics. Inspired by WoW Retail Mythic+ and Fellowship.
3. **A world with personality.** Whimsy and humor sit next to real danger, with a strong art identity over realism. Inspired by W101's school-of-magic charm and AQW's goofy, self-aware tone. **\[GUESS\]** on tone: lighthearted over grimdark.
4. **Always something to chase.** Cosmetics, titles and collections give a reason to log in that is not just power. Inspired by AQW's huge cosmetic catalog and GW2's fashion endgame.

**Name: Wyrdmark.** "Wyrd" is the Old English word for fate. A wyrdmark is the mark a bargain leaves on you: swear a vow to one of the courts under the hills and you gain its power, and your fate is changed. Players choose their own bargains, so they make their own fate.

**Setting.** **The Hollow Courts**, an original dark Celtic fairy tale (decided 26 Dec 2026). Fairy courts under the hills grant power for a vow, and every vow has a price. Vows are how magic works, so the vow system is the heart of the lore, not a bolt-on. Each dungeon is a hollow court whose ruler broke a vow, and each can borrow from a different Celtic culture. The hub, Hawmoor, is the truce town where no vow may be broken. Details: `specs/hollow-courts/spec.md`.

## Target group size

The game is built for one friend group of about 5 to 10 people, with content tuned for a Fellowship-style party of 4. That is "MMO-style", not massively multiplayer: a shared persistent world where you see your friends, not thousands of strangers.

**Starting point:** Gabriel plays solo at first, then 1 to 2 friends join. The v1 dungeon scales for 1 to 5 players (widened from 3 on 2026-12-25).

**Dungeons scale by player count.** Each dungeon is one zone that adapts to the party size (1 to 5 players). Smaller or larger parties get different paths, routes or starting spots, and different or tweaked boss mechanics.

- **\[GUESS\]** One shared loot table across party sizes.
- **Decided 2026-12-25:** Saltgrave Barrow has two possible starting spots for each of these party sizes: 1 or 2, 3 or 4, and 5. See `specs/saltgrave-barrow/spec.md`, "Starting spots".

| Group shape | Size | What it plays | Inspired by |
| --- | --- | --- | --- |
| Solo | 1 | Questing, crafting, collecting, daily chores | W101, AQW |
| Duo or trio | 2 to 3 | Open-world events, elite areas, easy dungeons | GW2 dynamic events |
| Core party | 4 | Dungeons and their hard modes; the main event | Fellowship, WoW Mythic+ |
| Whole crew | 8 to 10 **\[GUESS\]** | One raid or world boss per content drop | WoW Classic/Forever raids, GW2 world bosses |

- **\[GUESS\]** Players: 5 to 10 friends, on PC, mostly playing together 1 to 3 evenings a week.
- **\[GUESS\]** A raid tier at 10 players only if the group really hits 10 regularly; otherwise dungeons are the endgame.
- Every group size should be fun when the others are offline, so nobody is blocked waiting for the crew.

## Core gameplay loop

The loop has three speeds. The 4-player Fellowship-style dungeon sits in the middle of all three.

1. **Session loop (1 to 3 hours):** gather in the hub town, pick a dungeon or event, run it, split the loot, spend it, log off.
   - Inspired by Fellowship's tight, replayable dungeons and the WoW Retail Mythic+ "one more key" pull.
2. **Weekly loop:** a weekly bonus chest for clearing harder dungeon tiers, a rotating dungeon modifier, and one crew-wide goal (raid or world boss).
   - Inspired by WoW Retail's Great Vault and affixes, and GW2 world boss timers. **\[GUESS\]** that a weekly reset fits a friend group's schedule.
3. **Long-term loop (months):** level a character to the cap, then build out alt classes, cosmetics, titles and collections between content drops.
   - Inspired by AQW's constant cosmetic releases and W101's world-by-world story arcs.

Solo filler between group nights: quests, crafting, gathering, housing and collections, so friends who play on different nights still move forward. Inspired by W101 housing and gardening, and WoW Classic/Forever professions.

## Combat style

Fellowship's combat is the base: real-time, hotbar abilities with free movement, cast bars and interrupts, and a tank, healer and 2 DPS trinity. The table shows what the other games would add or trade away, kept for reference when designing each system:

| Style | Games | Strength for us | Cost for us |
| --- | --- | --- | --- |
| Real-time tab-target with dodging | Fellowship, WoW Retail, WoW Classic/Forever, GW2 | Skill shows, dungeons feel intense | Hardest to build: netcode, animation, AI |
| Simple real-time, few skills | AQW, AQ3D | Fast to build, easy to learn | Shallow; mastery barely shows |
| Turn-based with a card deck | W101 | Easiest netcode, deep build crafting, friends can chat mid-fight | Slower pace; dungeons lose reaction skill |

Proposed rules **\[GUESS\]**:

- 6 to 8 active abilities per character, not WoW's 30. Inspired by GW2's skill bar and Fellowship's focused kits.
- Boss mechanics you must move or interrupt for. A red shape on the ground shows only the ones you couldn't read from the boss's movement and cast bar (2026-12-26, `specs/combat-look/spec.md`). Your own abilities always show their zone, as in SMITE.
- Class-based, not hero-based: each class has an optimal rotation, and playing it well is the skill. Inspired by WoW Retail and WoW Classic/Forever.
- Some classes are hybrids that can fill two roles through their specs; others are pure and are better at their one job. Classes don't have to be equals (class identity rule, 2026-12-21, `specs/class-identity/spec.md`). Inspired by WoW Retail hybrids and pure classes.
- A build layer (talents or a deck of passives) for theorycrafting. W101's deck building is the model for how this can feel collectible.

## Progression

Power progression ends at the level cap; after that, growth is sideways (alts, cosmetics, collections) plus a short gear ladder per content drop. This keeps friends who play less from falling too far behind.

- **Levels:** Fellowship heroes do not level, and that is the base. Open idea: a short story journey per world (W101) that unlocks dungeons instead of levels.
- **Gear:** the main power chase; see Gearing, enchanting and runes below.
- **Horizontal progression:** new weapons and skills that add options, not raw power. Inspired by GW2's mastery and build systems.
- **Cosmetics and collections:** transmog, dyes, titles, mounts and pets as the long chase. Inspired by AQW's enormous wardrobe, GW2 fashion and W101 pets.
- **Classes:** **\[GUESS\]** WoW-style classes with tank, healer and DPS specs. Open: one class per character, or switch classes on one character like AQW?
- **Professions:** a light crafting and gathering layer that feeds dungeons. Inspired by WoW Classic/Forever, where crafters matter to the group.

## Gearing, enchanting and runes

Gear is the main reason to run dungeons, and Gabriel confirmed this baseline on 15 Dec 2026. It has three layers: what drops, what you enchant onto it, and what you carve into it. Every number below is an example; real values belong in a later gearing system spec.

### Drops

- Each dungeon has its own loot table, and specific bosses drop specific pieces. Inspired by WoW and Fellowship.
- Most dungeons have one **chase item**: rare, exciting, worth farming for.
- Each piece rolls extra stats from a weighted pool, so two copies of the same item can differ. Inspired by WoW Retail secondary stats and Fellowship gear modifiers.

**Loot model.** Gear is personal loot, rolled for each player on every boss kill:

| Outcome per boss kill | Chance |
| --- | --- |
| A gear piece | 70% |
| Materials only | 20% |
| Gear and materials | 10% |

This keeps steady progress like Fellowship's personal loot without guaranteed drops cutting the chase short. Rare best-in-slot enchant recipes are the exception: they drop once for the group, and everyone who wants one rolls, with the highest roll winning, as in WoW group loot.

**Wyrd, the luck meter.** A player's luck is their Wyrd, a fate meter built from their clear streak and feat luck. It rises with every clear and improves drop odds, so "my Wyrd is high, the drop is coming" is part of the chase. Exact rules live in the gearing system spec.

### Enchanting (replaces Fellowship's item set bonuses)

- Every gear slot can be enchanted.
- Unwanted gear is salvaged into materials (dust, shards, essences) that pay for enchants. Inspired by WoW disenchanting.
- Enchant recipes come from three sources:

| Source | Drop chance | Power | Who wants it |
| --- | --- | --- | --- |
| Vendor | Always available | Baseline | Everyone, as a starter |
| Trash mobs | Very low, for example under 1% **\[GUESS\]** | Very strong | Any class |
| Bosses | Low | Best in slot for one class and one slot | Each boss carries enchants for several classes, for example the best Warrior helm enchant and the best Mage glove enchant, so everyone has a reason to run every dungeon |

- **Set bonuses live in enchants: matching enchants across slots unlock bonuses, and gear pieces carry no set bonus of their own**.

### Runes, now called vows (replace Fellowship's gems; inspired by W101 pins and WoW gem sockets)

Since 26 Dec 2026 players see **vow** for rune, **bargain** for fusion and **breaking the vow** for polishing. The rules below are the same. The text keeps the old words until the game changes (`specs/hollow-courts/spec.md`).

- Any piece can have a rune carved into it for extra stats.
- One rune is clean and predictable.
- A second rune on the same piece interferes with the first. The two fuse into a hybrid with weaker stats plus a twist. Example: +100 health and +200 mana fuse into 40 to 80 health, 90 to 210 mana, and crits cost 3% to 6% of max health.
- Fusion results roll inside ranges, so a lucky fusion is its own chase.
- Cap of 2 runes per piece. When the second rune is carved, the two merge into one fused rune and the piece is maxed out. Each rune pair has a fixed fusion result, so combinations stay finite and designable.
- Fusions are hidden. The first time a player tries a rune pair, the preview shows only "???". Once discovered, the result is saved to their recipe book and previewed from then on.
- The fusion table is a **secret recipe book**. No list is published in game; players discover combinations by experimenting and record them in a recipe book. **The book only ever holds what the player has** found.
- Rune families: one rune per stat, one per damage type (the elements), and later one per weapon type.
- Enchants and runes can boost the same stat on the same piece.
- - Each rune pair has a known fusion family, and carving rolls one of its outcome tiers. Example, **Phoenix** (Fire + Haste):

  | Outcome tier | Chance | Result |
  | --- | --- | --- |
  | Plain blend | 60% | Fire and haste mixed, no twist |
  | Phoenix | 30% | Fire and haste, plus a Burning stack on you for every spell cast; it loses 1 stack while you move and 0.5 while you stand still **\[GUESS\]** per second |
  | Overcharged Phoenix | 6% | Maximum stat rolls, plus the Burning drawback |
  | Blessed Phoenix | 3% | Maximum stat rolls, plus a stacking fire buff on crit and no drawback |
  | Mythic Phoenix \[GUESS\] name | 1% | Burning stacks plus a random Rebirth proc. For 20 seconds after it procs, dying to fire damage resurrects you at full health and mana with a 10-second crit damage buff. The play: build Burning high, then time your own fiery death inside the window and use big cooldowns. Cooldown: 15 minutes, to retune once dungeon length is known. Open: proc chance. |
  - **\[GUESS\]** tier names; a Burning stack cap is still to be set.
- Runes stay on a piece no matter what, including when it is unequipped or stored in bags or the bank. The only way to clear them is to polish the piece, which removes all its runes. Polish materials drop from bosses and can also be bought from a material merchant for gold (or the game's main currency). Swapping in a different piece is how players use another rune setup.

## Challenge content (later, not v1)

Solo and group challenges are hand-built boss fights or scenarios with rising difficulty tiers, and clearing them unlocks rewards dungeons cannot give. Inspired by WoW's Mage Tower.

| Mode | Who | Rewards |
| --- | --- | --- |
| Solo challenge | 1 player, tuned to their class and spec | Spell ranks: stronger versions of key class spells; class passives; top-tier enchant recipes |
| Group challenge | Full party of 4 **\[GUESS\]** | Top-tier enchant recipes; group-flavored passives **\[GUESS\]** |

- Each tier is a skill check, not a gear check: harder tiers test the rotation and mechanics. **\[GUESS\]**
- Spell ranks and passives are earned once and kept, so they reward mastery without a grind.

**Rule: life-saving procs.** In solo challenges and solo events, a death reversed by a life-saving proc (Phoenix Rebirth or any future one) does not count as a failure. The encounter only fails if the player stays dead.

## Social features

The friend group is the guild: social features help a known crew play together, not strangers find each other.

- **Shared hub town** where everyone shows off gear and gathers before a run. Inspired by AQW's Battleon and W101's Ravenwood commons.
- **Group-first rewards:** no loot competition among friends; everyone gets their own drop. Inspired by GW2 personal loot and Fellowship.
- **Open-world events anyone nearby joins** with no invite needed. Inspired by GW2 dynamic events.
- **Guild hall or housing** the crew builds together. Inspired by W101 housing and GW2 guild halls.
- **Level sync** so a new or casual friend can play with veterans. Inspired by GW2 down-scaling and W101's sidekick feel. **\[GUESS\]**
- **Crew trophies:** a shared wall of first kills, best dungeon times and rare drops. Inspired by Fellowship and WoW Mythic+ leaderboards, scoped to the friend group.
- **\[GUESS\]** Voice chat stays on Discord; in-game chat stays basic.

## Non-goals

These are out of scope for version 1, so the project stays buildable by one learner with AI help.

- Hundreds of concurrent players, sharding or a public server.
- Monetization, a cash shop or anti-cheat.
- Open-world PvP. **\[GUESS\]** An arena might come later.
- A player-driven economy or auction house.
- Voice acting, cinematics or a huge open world. One hub and a handful of zones and dungeons is the target.
- Recreating any of the six games. They inspire systems and feelings; the world, characters and art are original.

## Open questions for Gabriel

- [ ] Fellowship is the base: which part of it do you most want to change or make your own?
- [ ] Partly decided: Gabriel plays solo at first, then with 1 to 2 friends. The v1 dungeon scales for 1 to 3 players. Theme decided: The Hollow Courts, a dark Celtic fairy tale where vows are magic.
- [ ] Tone and art: whimsical and bright (W101, AQW) or grounded fantasy (WoW, GW2)? 2D, stylized 3D, or low-poly?
- [ ] What moment from these six games do you most want your friends to feel? One story is worth more than a list.
- [ ] Which game from the six do you play most right now, and what bugs you about it?
- [ ] One class per character, or switch classes on one character like AQW?
- [ ] Platform: PC only, or also browser or mobile like AQW and AQ3D?
- [ ] Decided: v1 is one playable dungeon.

Gearing follow-ups:

- [ ] Decided: 2 runes per piece, merging into one fused rune.
- [ ] Decided: only polishing clears runes, and it clears all of them.
- [ ] Decided: polish materials both drop from bosses and sell at a material merchant.
- [ ] Decided: boss enchant recipes use group rolls, and the highest roll wins.
- [ ] Decided: enchants and runes can boost the same stat.

Challenge follow-ups:

- [ ] Should spell ranks from challenges be pure power, or sidegrades that change how a spell plays?
- [ ] Are challenges tuned with gear normalized, so a fresh character can try them?
