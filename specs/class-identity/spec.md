# Class and spec identity spec (applies to every class, spec, dungeon and gear design)

Draft, 2026-12-21. Asked for by Gabriel on 2026-12-21. This is a cross-cutting spec: it has no code of its own. It sets rules that every other spec follows, and it lists what each existing spec has to change. \[Guess\] marks a call made without Gabriel.

## Overview

Wyrdmark will have many classes, and each class will later have more than one specialization ("spec": a version of the class with its own role or playstyle, like WoW's Holy and Shadow Priest). Every class and every spec needs a reason to exist and an identity of its own.

Gabriel's words (2026-12-21): "just because they both exist in the game doesn't mean they HAVE to synergize or have to be equals in the wholistic encompass of the game." In WoW, not every class has Paladin-style blessings. A Warrior's Battle Shout only gives attack power, which is useless to a Mage, and a Mage's Arcane Intellect is useless to a Warrior. That is good design, not a flaw.

So the goal is **"every spec has a reason to be brought"**, not **"every spec brings the same things"**.

**Inspiration.** WoW Classic and Retail (class-owned buffs and curses, stat-specific buffs, pure classes vs hybrids), Fellowship (each hero has one clear job), and the Saltgrave rule that environments favour some builds and hurt others.

**Why it matters for scaling.** If every class must give one buff, one debuff, one of every tool and the same total value, then each new class is a copy with new paint, and each new class makes the balance harder. If each class only has to be wanted *somewhere* and be good at *its* thing, new classes add variety instead.

## Words used here

- **Class:** what you pick for a character (Barrow Knight). One class per character.
- **Spec:** a version of a class with its own role or playstyle. v1 has one spec per class. Later classes may have 2 or 3.
- **Loadout:** the abilities you slot inside a spec (classes spec, "Ability loadouts"). A loadout changes how you play a spec. A spec changes what the class *is for*.
- **Identity card:** a short table every class and spec must have (see I1).
- **Group contribution:** anything a class gives other players: a party buff, an enemy debuff, a utility spell, a resurrect, a role.

## Requirements

- **I1 Identity card.** GIVEN a spec for a new class or a new spec of a class, WHEN it is written, THEN it has an identity card with: fantasy, role, signature (what only it does, or does best), weakness (what it is bad at), group contribution (may be "none beyond its role"), stats it wants, and environments that favour and hinder it. A spec without the card is not ready for building.
- **I2 Not equals.** GIVEN two classes or specs, WHEN one is designed or tuned, THEN they do not have to match in tools, utility, buffs or synergy. The only shared bar is I3.
- **I3 The fairness floor.** GIVEN any spec, THEN (a) it can clear solo content at its role's pace (classes spec "Role damage" and Lone Path), and (b) there is at least one group, fight or dungeon where a player would pick it over the others. Nothing more is promised.
- **I4 Group contributions are owned, not handed out.** GIVEN a class or spec, WHEN its group contributions are designed, THEN it may have none, one or several. There is no template of "one buff per class". Two specs of the same class may give different things.
- **I5 Targeted buffs are allowed.** GIVEN a party buff, debuff or aura, WHEN it is designed, THEN it may help only some classes: one main stat, one resource, one damage type or one role. A buff that does nothing for some classes is fine (the Battle Shout rule).
- **I6 Buff families don't stack.** GIVEN two buffs that boost the same thing (for example two different +main stat buffs), WHEN both are active, THEN only the stronger one counts. Each buff names its family in its data file. This keeps "bring one of everything" from being required as more classes arrive. \[Guess\]
- **I7 Talent choices stay owned.** GIVEN alternate buffs or curses picked in a talent tree (Gabriel, 2026-12-21: like Paladin blessings or Warlock curses), WHEN a player picks one, THEN it is an option of that class or spec only, and some options are better for certain classes and fights than others.
- **I8 Different stats and resources.** GIVEN the stat list (gearing spec), THEN main stats are shared by *families* of classes, not all classes, so a main-stat buff, rune or enchant can be useless to some classes. Each class has its own resource and resource rules; a resource buff helps only the classes that use it.
- **I9 Shared kit is a floor, not a template.** GIVEN the classes spec's shared kit rules (interrupt, movement, defensive, self-heal), WHEN a future class or spec is designed, THEN it keeps enough of them to meet I3 solo, but the strength of each tool may differ a lot, and a class may trade one away for something that defines it. The v1 classes keep all of them. \[Guess\]
- **I10 Class mechanics differ.** GIVEN a new class, WHEN its core mechanic is designed, THEN it does not have to use the Rune Slate. The v1 classes share the Slate; later classes may have their own unrelated mechanic (open question in the classes spec).
- **I11 Gear may favour.** GIVEN a chase item, Cyan item, enchant set or rune fusion, WHEN it is designed, THEN it may be strong for some classes and weak for others. Every class still has a reason to run every dungeon through its own best-in-slot recipes (dungeon specs: one rare recipe per class per boss, decided).
- **I12 Dungeons may favour.** GIVEN a dungeon, boss or affix, WHEN it is designed, THEN it does not have to give every class an answer. It follows the environment rule (some builds shine, some struggle), and it still meets I3 (a) solo for every class, maybe slower.
- **I13 The review gate.** GIVEN a PR that adds or changes a class, spec, party buff, set bonus, chase item or dungeon, WHEN it is reviewed, THEN its spec says which identity rules it touches, and the identity card of any affected class is updated.

## Identity cards for the v1 classes

Filled in from the classes spec and the decisions so far. Each class has one spec in v1. Future spec ideas are only ideas.

### Barrow Knight (tank)

| | |
| --- | --- |
| Fantasy | A grave-cursed knight bound to an ancient barrow, swinging a two-hander. |
| Role | Tank. |
| Signature | Gets stronger the more it is hit: damage taken becomes Grit, Grit becomes lifesteal. |
| Weakness | Low single-target damage (about 30% of a DPS in groups). Slow solo clears (about 1.5x a DPS). Short range, unless the build takes Grave Volley, which gives up the biggest shields and heals. |
| Group contribution | Threat, taunt, and Marrow Rend (its target takes more damage from everyone). Its party buff comes from the group roles spec and must follow I4 to I6. |
| Stats it wants | Its own main stat (a physical, melee family \[Guess\]), then a Mastery-style Grit stat. |
| Favoured by | Big AoE pulls; Wispmire's peat (Rot Field lingers); fights that hit hard and often. |
| Hindered by | Kiting fights and long-range mechanics. |
| Future specs | Open. Idea from the classes spec: a melee damage spec. |

### Ogham Seer (healer)

| | |
| --- | --- |
| Fantasy | A Celtic tree-script druid of standing stones. |
| Role | Healer. |
| Signature | Aimed stone-shot heals (Pebbles, Dust) and planted Ogham Stones. Heals by aiming, not by clicking frames. |
| Weakness | The lowest damage (about 20% of a DPS in groups, about 2x slower solo). Heals can miss if aimed badly. Its melee spender, Thornquake, only pays off in danger. |
| Group contribution | Healing and one combat resurrect per encounter. Its party buff comes from the group roles spec and must follow I4 to I6. |
| Stats it wants | Its own main stat (a spell family \[Guess\]), then cast speed and healing stats. |
| Favoured by | Stacked groups; Wispmire's peat (stones take root and last longer). |
| Hindered by | Spread-out fights and fog that hides allies. |
| Future specs | Open. |

### Stormcaller (DPS)

| | |
| --- | --- |
| Fantasy | A sea-storm caster of lightning and water. |
| Role | Damage. |
| Signature | Drench Soaks enemies; lightning arcs to Soaked enemies. Best when targets are wet. |
| Weakness | Fragile, most of all when it stands in melee for Hammerfall. Much slower without Soaked targets (sims: about 2x). Shut down where lightning is grounded. |
| Group contribution | Damage. Nothing else is promised. Its party buff comes from the group roles spec and must follow I4 to I6. |
| Stats it wants | Its own main stat (a spell family \[Guess\]), then Haste and Crit. |
| Favoured by | Saltgrave's water (everything is Soaked). |
| Hindered by | Wispmire's peat (grounds lightning), dry fights, single targets far from others. |
| Future specs | Open. |

**Main stat families \[Guess\].** Two families to start: a physical family (Barrow Knight, future melee classes) and a spell family (Ogham Seer, Stormcaller, future casters). Names are open; they must be world-wide names (naming rule). With this, a spell-family buff helps the Seer and the Stormcaller and does nothing for the Knight, which is the Battle Shout rule working as intended.

## Audit of existing specs (2026-12-21)

What each spec says today that clashes with these rules, and what changed. Specs already on `main` were changed in this PR. Specs that live in open PRs were not touched here (so those PRs don't get merge conflicts); the change is listed for whoever finishes that PR.

| Spec | Clash | Change |
| --- | --- | --- |
| `docs/vision.md` | "Every class can fill at least two roles." | Changed here: some classes are hybrids, some are pure and better at one job. |
| `specs/classes-combat` | "Rune Slate (shared class mechanic)", "Shared kit rules" for every class, one main stat per class. | Changed here: the Slate is shared by the v1 classes only (I10); the kit rules are a floor (I9); stats point to I8. Added an identity line and an open question on stat families. |
| `specs/gearing` | "Main stat (per class)". | Changed here to "per class family" (I8). |
| `specs/wispmire-hollow` | Goal "Give every class one strong tool and one problem to solve, so no class is shut out." | Changed here: some classes will struggle and that is the point; every class can still clear it solo (I12). |
| `specs/saltgrave-barrow` | None. One recipe per class per boss already gives every class a reason to run it. | No change. |
| `specs/prototype-v0` | None. | No change. |
| `specs/group-roles` (PR #13) | "Each class brings one always-on buff to the whole party, so every class is welcome in every group" (overview item 4, Party buffs, G9). All three buffs help everyone. | **Needs change in PR #13:** drop "one buff per class"; buffs follow I4 to I7 (owned, may be targeted, families don't stack, talent options later). The group roles thread is redesigning these now. |
| `specs/build-discovery` (PR #16) | B1: every class has the same 12-button bar. B21: every class gets the same minimum of choices. | **Small change when merged:** the bar frame stays (confirmed 2026-12-17), but a future class or spec may swap a slot kind, like the Stormcaller already leaves Role empty (I9). B21 is a floor for choice, which is fine. |
| `specs/classes-combat` changes in PRs #2 and #16 | "All three classes share one combat frame ... a 3-slot Rune Slate", "Every class works like Neverwinter". | **Small change when merged:** "All three v1 classes"; the loadout model applies to every class (decided), the Slate does not (I10). |
| `specs/cairnmoor` (PR #17) | None found. Events reward everyone who helped, which is fine. | When events are tuned, they may favour some classes (I12). |
| `specs/mark-ladder` (PR #10) | None found. | Weekly affixes may favour or hurt some classes on purpose (I12). |
| `specs/weekly-progression`, `specs/hub-town`, `specs/online-coop`, `specs/settings-onboarding`, `specs/models-telegraphs`, `specs/game-feel`, `specs/cosmetics` (PRs #9, #12, #14, #15, #7, #11) | None. These are account, UI and network systems, where every class *should* be treated the same. | No change. |

## Tasks

- [x] **IT1** Write this spec and the identity cards for the v1 classes. (I1)
- [x] **IT2** Add the rule to `CLAUDE.md` and `docs/decisions.md`, and fix the clashes in specs on `main` (audit table). (I2, I8 to I12)
- [ ] **IT3** PR #13: rewrite the party buffs to follow I4 to I7. (Group roles thread.)
- [ ] **IT4** When PRs #2 and #16 merge: the wording changes in the audit table. (I9, I10)
- [ ] **IT5** Gearing: name the main stat families and give buff data a `family` field so I6 can be built. (I6, I8)
- [ ] **IT6** Before any new class or spec: fill in its identity card first. (I1, I13)

## Open questions

- [ ] Main stat families: two (physical and spell) or three (for example strength, agility-style and spell)? And their names.
- [ ] I6: should two buffs in the same family never stack (WoW style), or stack at a reduced amount?
- [ ] I9: is it OK for a future class to have no interrupt, or no movement ability, if it gets something else that defines it?
- [ ] vision.md: should *every* class have a second spec eventually, or can some classes stay single-spec?
