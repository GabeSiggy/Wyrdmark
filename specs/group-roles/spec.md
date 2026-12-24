# Group roles spec: threat, taunt, group healing and party buffs

Draft, 2026-12-20. \[Guess\] marks a call made without Gabriel. Numbers live in `data/tuning/group_roles.tres` (and the class tuning files where they already were).

## Overview

v1 has one class per role: the Barrow Knight tanks, the Ogham Seer heals and the Stormcaller deals damage. Solo, each class carries itself (Lone Path). In a group, each class should have a job that only it does well, so that a party of three feels stronger than three solo players standing near each other.

This spec adds the systems that make those jobs real:

1. **Threat.** Every enemy keeps a list of who has hurt it (its *threat table*) and attacks whoever is highest. The tank makes far more threat than anyone else, so enemies stick to it.
2. **Taunt.** The tank's Grave Call forces an enemy to attack the tank for a few seconds and puts the tank on top of its threat table.
3. **Group healing that matters.** In a group, enemies hit hard enough that the party needs the healer, the healer can see everyone's health, and healing makes a little threat so a healer can pull enemies off a sloppy tank.
4. **Party buffs and curses.** Some classes bring a party buff or an enemy curse that fits their fantasy. Classes are not symmetric: a class may bring several options, one, or none, and a buff may help only some classes (class identity spec, PR 18, I4 to I8).
5. **Practice without friends.** Stand-in party members (*party bots*) fill the missing roles, so Gabriel can practise his role before co-op lands.

**Goals**

- A party with a tank, a healer and a DPS clearly beats one without, without making any mix unplayable.
- Each role has a skill to master: the tank keeps every enemy, the healer keeps everyone alive and manages mana, the DPS does damage without pulling enemies off the tank.
- Solo play does not change. Threat, party buffs and party frames do nothing when you play alone.

**Out of scope:** the online co-op itself (separate co-op spec and thread), more than 3 players, threat-reducing abilities for DPS (later), a real raid frame with click-to-heal (later).

**Inspiration.** WoW Retail and Fellowship: enemies attack the highest threat, tanks make about 5 times the threat, taunt gives the top spot, healing makes half threat split across the fight, and each class brings a party buff that doesn't stack with itself.

## Threat

- Every enemy and boss has a threat table: each party member who hurt it (or healed someone it is fighting) and how much threat they have.
- **Damage makes threat**: 1 threat per point of damage, times the class threat multiplier. Barrow Knight 5x \[Guess\], everyone else 1x. Damage over time (Marrow Rend's bleed) counts.
- **Healing makes threat**: half a point per point of healing actually done (overhealing is free) \[Guess\], split evenly between every enemy in combat.
- **Who the enemy attacks**: the living party member with the most threat. To stop enemies flickering between two players, someone must beat the current target's threat by 10% \[Guess\] to take it over (WoW uses 110% in melee and 130% at range; one rule is simpler to learn).
- **Pulling**: an enemy that engages without being hit (you walked into its aggro range) puts the nearest party member on its table with 1 threat, so it has someone to chase.
- **Death**: a dead party member drops off every table. The enemy turns to the next highest.
- **Reset**: an enemy that resets (wipe, leash) forgets its whole table.
- **Solo**: the table only ever holds you. Nothing changes.

## Taunt

- **Grave Call** (Barrow Knight, 8s cooldown, off the GCD) already exists. In a group it now:
  - sets the Knight's threat on the target to 10% \[Guess\] above the current top, and
  - forces the target to attack the Knight for 3s (`taunt_seconds` in `barrow_knight_tuning.tres`), whatever the table says.
- Bosses can be taunted. There are no taunt-immune enemies in v1.
- The stand-in tank bot uses the same rule.

## Group healing that matters

- **Party frames.** In a group, the HUD shows a small frame for each other party member: name in class colour, a health bar, and "DEAD" when they fall. The healer reads these to pick who to aim at. Solo, there are none.
- **Healing threat.** As above, so a healer pouring out heals during a pull can pull enemies off a tank that doesn't hold them, and a tank's taunt has a real job.
- **Group pressure.** Lone Path turns off in a trio (classes spec C10) and enemies hit 20% harder (`damage_by_party_size`). The target: in a trio, a Barrow Knight tanking a Saltgrave boss without a healer loses health faster than its own heals bring back; with the Seer healing, the party survives the fight. The trio drill autotest measures this, and boss numbers get tuned to hit it.
- **Seer tools already built** that now matter in groups: Pebble Shot heals the first ally hit, Dust Scatter heals every ally in its cone, Ogham Stones pulse heals to allies within 8m, Grove Circle heals everyone inside, Living Stone sends 30% of the Seer's damage to the lowest-health ally, and Return from the Mound revives a fallen ally once per encounter.

## Party buffs and curses

**Identity first, not symmetry (Gabriel, 2026-12-21).** Classes do not all bring the same kind or number of group tools, and a buff doesn't have to help everyone. In WoW a Warrior's shout gives Attack Power, which is useless to a Mage, and not every class has a Paladin-style blessing. Wyrdmark works the same way: each class (and later each specialization) brings what fits its fantasy, and some bring nothing but their role. Future classes follow this rule too.

- **They are loadout passives (Gabriel, 2026-12-21).** Each option sits in its class's passive pool (build discovery spec, PR 16). Slotting one costs one of your 2 passive slots, so bringing a buff is a real choice against your other passives. Later talent trees may add more.
- A **party buff** helps its owner and every party member. **It applies to you solo too** (Gabriel, 2026-12-21): it isn't only for others. Some only help some classes.
- A **curse** goes on enemies its owner hits, for 8s, solo or in a group.
- Buffs that boost the same thing (the same `family` in data, \[Guess\] names) never stack.
- The HUD's buff row shows "Party: ..." and the target frame shows curses.

| Class | Option | Kind | Effect \[Guess\] | Good for | Useless for |
| --- | --- | --- | --- | --- | --- |
| Barrow Knight | **Grave Warcry** | Party | +5% physical damage | Weapon fighters (the Knight now, future melee classes) | Casters: the Stormcaller and Seer get nothing |
| Barrow Knight | Curse of the Grave | Curse | Enemies deal 6% less damage | Big melee hitters like Brannoc | Fights where the danger is mechanics, not hits |
| Ogham Seer | **Sap Blessing** | Party | Mana and Sap come back 15% faster | Casters (Stormcaller, Seer) in long fights | The Knight: Grit doesn't regenerate |
| Ogham Seer | Birch Blessing | Party | Heal 0.4% max health per second in combat | Long fights, a Seer who wants to attack more | Short fights and burst damage |
| Ogham Seer | Hawthorn Hex | Curse | Enemies take 4% more damage from everyone (stacks with Marrow Rend) | Fights that must end fast | Fights where healing is the problem |
| Stormcaller | **Squall Hex** (only option) | Curse | Enemies move and cast 15% slower (trash casts; bosses only move slower) | Kiting, adds, catching casts to interrupt | Bosses that stand still |

- The Stormcaller brings no party buff at all: its group job is damage and Soaking enemies for everyone's lightning. The Knight's group job is mostly threat and taunt, plus Marrow Rend making its target take 5% more damage.
- Numbers are in `data/party_buffs/*.tres`, one file per option.

## Party bots (practice stand-ins)

Until online co-op exists, party bots let one player practise a group role. They are simple: no rotation, just steady numbers from data.

| Bot | Role | Behaviour |
| --- | --- | --- |
| Shieldbearer | Tank | Runs to the enemy that is attacking someone else and taunts it (8s cooldown), hits for low damage at 5x threat, and takes 30% less damage. |
| Mender | Healer | Stays at range and heals the lowest-health party member every 1.5s. Revives nobody. |
| Striker | DPS | Stays at range and hits the tank's target (or the nearest enemy in combat) for steady damage. |

- Bots fill the roles your class doesn't: a Knight gets a Mender and a Striker, a Seer gets a Shieldbearer and a Striker, a Stormcaller gets a Shieldbearer and a Mender.
- Bots get party buffs and bring the passives in their data file (Shieldbearer Grave Warcry, Mender Sap Blessing, Striker Squall Hex).
- Bots can die. The Seer's Return from the Mound revives them. They come back at full health when the drill resets.
- **Group Drill (Training Yard).** A standing stone near the class corner. E starts a drill: your two bots appear, party size becomes 3, and a pack of 3 Saltgrave trash spawns that respawns 5s after it dies. E again ends it and puts party size back to 1. Bots and drill enemies are for practice; they don't appear in the dungeon yet.

## Requirements

IDs start with G (group).

- **G1 Damage threat.** GIVEN an enemy in combat, WHEN a party member damages it, THEN that member's threat on it rises by the damage times their class threat multiplier (Barrow Knight 5, others 1).
- **G2 Healing threat.** GIVEN N enemies in combat, WHEN a party member heals for X (overhealing not counted), THEN each of those enemies adds X × 0.5 / N threat for the healer.
- **G3 Target choice.** GIVEN an enemy attacking member A, WHEN member B's threat exceeds A's by more than 10%, THEN the enemy switches to B; otherwise it stays on A.
- **G4 Pull.** GIVEN an idle enemy, WHEN it engages without being hit, THEN the nearest living party member is added to its table and becomes its target.
- **G5 Death and reset.** GIVEN a party member on an enemy's table, WHEN that member dies, THEN the enemy attacks the next highest living member. WHEN the enemy resets, THEN its table empties.
- **G6 Taunt.** GIVEN an enemy attacking someone else, WHEN the Barrow Knight lands Grave Call on it, THEN the Knight's threat becomes at least 110% of the top threat and the enemy attacks the Knight for `taunt_seconds`, even if someone else gains more threat in that time.
- **G7 Tank holds threat.** GIVEN a Barrow Knight and a DPS of equal damage on one enemy (classes spec C13), WHEN both attack it for 10s, THEN it attacks the Knight.
- **G8 Solo unchanged.** GIVEN a solo player, WHEN they fight, THEN enemies attack them as before and no party frames show. Their own slotted buff or curse still works (G9, G18).
- **G9 Party buffs.** GIVEN a member with a party buff passive slotted, WHEN they are solo or in a party, THEN they and every party member get it once; two buffs of the same family never stack.
- **G10 Party frames.** GIVEN a party of 2 or more, WHEN the HUD draws, THEN it shows each other member's name, health and dead state.
- **G11 Threat on the HUD.** GIVEN a target enemy in a group, WHEN the HUD draws, THEN the target frame says who it is attacking, and a non-tank sees a threat warning once their threat reaches 90% of the top \[Guess\].
- **G12 Party bots.** GIVEN the Group Drill is on, WHEN the drill pack fights, THEN the bots for the missing roles fight it as above and count as party members for threat, buffs, healing and revives.
- **G13 Healing matters.** GIVEN a trio drill on a Saltgrave boss, WHEN no healer heals, THEN the tank's health trends down; WHEN the Seer (or the Mender) heals, THEN the tank survives. Measured by `--autotest=group`, tuned in boss data.
- **G15 Options.** GIVEN the data files, WHEN the game loads, THEN each class has its own list of options from the table above, each with a one-line description.
- **G16 Picking.** GIVEN a class's passive pool, WHEN the player slots a party buff or curse passive in their loadout, THEN they bring it; unslotted, they don't. (Slotting is the build discovery spec's loadout window.)
- **G17 Only who it fits.** GIVEN Grave Warcry, WHEN a member deals damage, THEN only physical hits are stronger. GIVEN Sap Blessing, THEN only Mana and Sap regenerate faster.
- **G18 Curses.** GIVEN a member with a curse passive slotted, WHEN they hit an enemy (solo or in a party), THEN the enemy has that curse for 8s. A curse is never a party buff.
- **G19 Not symmetric.** GIVEN the class lists, THEN classes may have different numbers and kinds of options, and a class may bring no party buff (the Stormcaller).
- **G14 Data-driven.** GIVEN a designer edits `group_roles.tres` or a bot's `.tres`, WHEN the game restarts, THEN the new numbers apply with no code change.

## Design (Godot)

- **`ThreatTable`** (`scripts/combat/threat_table.gd`, pure logic, unit tested): add, taunt, remove, tick, pick the target with the 10% rule. Keys are party member nodes. One per `EnemyBase` (`threat`).
- **`EnemyBase.attack_target()`** returns the node the enemy should swing at and walk to. `Enemy` and `BossBase.melee()` use it instead of `player()`. Boss mechanics that aim at "the player" (Hrafnkel's Name Runes and so on) are left alone; the co-op work will generalise them.
- **Party members** join the node group `party` (each `Player`, every `PartyBot`, and later remote players). They answer `threat_multiplier()`, `party_class_id()`, `take_damage()`, `receive_heal()`, `center()`, `is_dead`, `health`, `max_health`, `auras`.
- **`GroupBuffs`** (`scripts/combat/group_buffs.gd`, pure logic) and **`PartyBuffData`** (`data/party_buffs/*.tres`): each class's option list, active party buffs from every member's choice, multipliers, and which curse a hit applies. `Player.party_buff_ids()` reads the slotted passives (`ClassCombat.has_passive()`, PR 16); `Player` refreshes buffs every half second.
- **`PartyBot`** (`scripts/party/party_bot.gd`) with `PartyBotData` resources in `data/party/`: `shieldbearer.tres`, `mender.tres`, `striker.tres`.
- **`GroupDrill`** (`scripts/levels/group_drill.gd`): the Training Yard stone.
- **`GroupRolesTuning`** (`scripts/combat/group_roles_tuning.gd`, `data/tuning/group_roles.tres`): heal threat, switch margin, taunt bonus, threat warning, pull threat, party buff numbers and minimum party size.
- **Co-op hook.** Threat and target choice run wherever enemy AI runs (the host, in co-op). Clients only need to know each enemy's current target.

## Tasks

- [x] **GT1** `ThreatTable` with unit tests. (G1, G3, G5, G6)
- [x] **GT2** Enemies and bosses attack `attack_target()`; damage and healing make threat; Grave Call taunts. (G1, G2, G4, G5, G6, G8)
- [x] **GT3** `GroupBuffs` and the three party buffs on `Player`, with unit tests. (G9)
- [x] **GT4** Party bots, Group Drill stone. (G12)
- [x] **GT5** HUD: party frames, "attacking" line and threat warning, party buffs on the buff row. (G10, G11)
- [x] **GT6** `--autotest=group` (tank holds threat, taunt, healing threat, bots) and `--autotest=group_boss` (healer-matters check on Brannoc). (G7, G13) First result: a Knight with a Striker died 10 times in 5 minutes without a healer and once with the Mender.
- [ ] **GT7** Bots in the dungeon (pick a party at the portal) so whole runs can be practised as a trio.
- [ ] **GT8** Tune boss damage per party size to meet G13 once Gabriel and a friend have played by hand.
- [x] **GT9** Party buff and curse options as passives, identity-first table, solo too. (G15 to G19) The passive ability files and pool entries go in with the loadout pool (PR 16).
- [ ] **GT10** More options per specialization and talent trees when those exist.

## Open questions

- Should DPS get a threat drop ability (like WoW's Feint or Fade)? Not in v1 \[Guess\].
- Bots in the dungeon (GT7): worth building before co-op, or wait for real friends?
