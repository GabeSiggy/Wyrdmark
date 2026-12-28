# Wreck Captain and Grief Binder | First design pass

**Status** — Two selected classes. Mechanics open for feedback. This is a design branch off main. No runtime classes here. The six-button browser studies in [#103](https://github.com/GabeSiggy/Wyrdmark/pull/103) are visual references. The new roles and mechanics below take precedence.

**Owner choices** — Wreck Captain is a tank who commands a ghost crew, pulls with an anchor and calls giant spectral artillery. Grief Binder is a hex priestess who heals through damage and connects friends and enemies through curses. Explore ammo, crew expenditure, life sacrifice and hex triggers. Exact rules remain open.

**[Guess] applies to everything below.** Identity rules I1–I3, I8–I10, I12 and I13 apply to both. I4–I7 also need review for party effects. Neither class requires the other. No new gear or permanent party buffs.

## Wreck Captain

*I promised every sailor a way home. Each order delays their return.*

| Identity | First pass |
| --- | --- |
| Fantasy and role | Drowned privateer. Tank who chooses where the fight happens. |
| Signature | Pull an enemy into a firing lane, then send crew to the guns or hold them back to brace. |
| Weakness | A missed volley wastes powder. A moving fight can leave a broadside behind. |
| Group contribution | Threat, positioning, interruption and short windows of cover. |
| Stats | Physical family, then durability and haste. |
| Terrain | Strong in bottlenecks and on open decks. Scattered enemies and forced movement spoil the line. |

### Two resources, one decision

**Shot** is loaded by landing ranged builder abilities. **Crew** answer successful melee builders and fight beside the Captain. Start testing with six shot and three sailors. Show six brass chambers and three visible silhouettes. No inventory ammunition, kill requirements or basic attack resource generation.

An order can spend crew directly. For optional reinforcement press **All Hands** to commit one ready sailor to the next eligible cast. Press again to cancel. Never auto-spend a sailor on a routine shot. A committed sailor performs the order, disappears into spray and vacates the slot. Recruit again through melee. No pet health bars or autonomous pulls.

| Ability | First playable behavior |
| --- | --- |
| Powder Run | Aimed pistol builder. Load two shot once per successful cast, even through a pack. |
| Press Gang | Cutlass sweep. Recruit one sailor on hit, even against a lone boss. |
| Weigh Anchor | Pull a movable target and taunt it. Against an anchored boss, taunt in place and brace the Captain. Never force a player into a hazard. |
| Dead Reckoning | Spend two shot on a delayed bomb. Reinforce to have a deckhand carry it with the target. |
| Black Broadside | Spend four shot. A ghost hull forms on the flank and fires across the previewed strip. Reinforce for a second crossing salvo. |
| All Hands | Toggle reinforcement. Show exactly which sailor and effect are committed. |
| Batten Down | Always-available-on-cooldown personal guard. Reinforce to extend cover to allies behind the Captain. |
| Hold Fast | Spend one sailor to intercept part of the next heavy hit. Does not replace baseline guard. |
| Keelbreaker | Spend up to three sailors on a coordinated melee slam. Each sailor adds a stagger pulse against susceptible enemies. |
| Chain Shot | Aimed interrupt that costs no shot. |
| Slip the Line | Short manual sidestep. |
| Salt Ration | Personal recovery independent of crew. |

**Passive candidates** — Old Hands makes sailors focus the Captain's last engaged target. Sea Legs rewards a well-timed guard with brief movement resistance.

**WC1** Given no resources, when a pull starts, then taunt, mitigation and an interrupt remain available. Credit crew and artillery threat to the Captain. Crew never start another encounter or take boss aggro.

**WC2** Given an order, when aim is cancelled or invalid, then no resources are taken. On valid release charge once, including a subsequent miss. Commit ammunition and crew together. An empty crew never locks out an ordinary cannon. Keep a melee-only resource outlet and a ranged-only damage path.

**WC3** Given two shot builders, two successful sweeps and a reinforced Broadside from empty, then four shot and one sailor are spent. One sailor remains for Hold Fast. Test against one immovable boss and a pack. No per-target multiplication of builders.

**WC4** Given a crowded fight, when artillery fires, then players can still see enemy warnings, feet and the landing area. Keep the hull outside the aiming line, show a low sea-green firing strip and offer reduced effects without camera shake. No physical hull collision.

## Grief Binder

*I can lift your hurt, but I must bind it somewhere.*

| Identity | First pass |
| --- | --- |
| Fantasy and role | Hex priestess. Proactive damage-based healer with a costly rescue. |
| Signature | Two kinds of hex form a healing network. Choose which end to burn when the group is in danger. |
| Weakness | Interrupted damage slows healing. Spending an enemy hex removes a source until reapplied. |
| Group contribution | Sustained party recovery, curse control and emergency healing. |
| Stats | Spell family, then cast speed and healing. |
| Terrain | Strong during sustained contact with marked targets. Breaks in line of sight and target immunity disrupt the loop. |

### Spend the connection

**Mercy** is a beneficial hex on a friend, including self. **Malice** is a curse on a foe. Use different shapes as well as colors. Mercy cannot be cleansed as hostile magic. Each Binder owns their own marks. Start with one Mercy per party member and up to three Malice targets. No timer chores on allies during combat. Recasting a hex refreshes it without stacking duplicates.

A marked ally hitting a cursed foe steals a small amount of life for themselves. The Binder's own direct hits instead create one shared healing pool for injured Mercy holders. Split by missing health. The Binder builds **Grief** on the struck curse, up to three pips. Pips describe the strength of that hex, with no additional mana-like bar. Unlike the Seer's oldest-first saplings, the player chooses the connection to spend.

| Ability | First playable behavior |
| --- | --- |
| Kindly Hex | Place Mercy on an aimed ally with a small immediate heal. Self-cast when solo. |
| Thread the Circle | Apply Mercy to allies inside an aimed circle so a five-player pull needs no five-cast setup. |
| Bitter Hex | Place Malice and deal a small opening hit. |
| Black Needle | Aimed damage builder. Feed the healing pool and add one pip to a marked foe. |
| Thorn Choir | Spread Malice within a cone up to the cap. Leave existing marks intact when full. |
| Toll the Bell | Spend the selected curse's pips on a party healing pulse. Keep both ends linked. |
| Last Rites | Consume the selected Malice and its pips for a stronger immediate group heal. Best just before the foe dies. |
| Cut the Thread | Consume one ally's Mercy for a large single-target rescue. Everyone else stays linked. |
| Blood Offering | Pay a safe amount of health for an immediate ally heal with no enemy required. Cannot kill the caster or pay with insufficient life. |
| Hush | Interrupt a cast. No hex required. |
| Widow's Step | Move a short distance while retaining connections. |
| Mourning Veil | Personal ward with modest self-recovery. Works without a target. |

**Passive candidates** — Shared Sorrow enables the Binder's pooled healing. Red Return enables allied lifesteal. For the first trial equip both by default. Revisit whether either should be innate before opening loadout choices.

**GB1** Given Mercy on two injured allies and Malice on a foe, when the Binder lands a qualifying hit, then one healing budget is split between them. With 30 and 10 missing and a test pool of 20, recover 15 and 5. Ignore dead, full-health and out-of-range recipients. Discard overflow. Solo Mercy can receive the whole pool.

**GB2** Given several enemies or overlapping Binders, when damage lands, then cap total healing per cast across all targets. Ally lifesteal has an individual rate cap and cannot stack from multiple Binders on one hit. Use actual damage excluding overkill. No healing from immunity, self-costs, summons, reflected hits, heals or triggered damage. A Binder's own hit never pays both routes. Award at most one pip per builder cast on its primary target.

**GB3** Given a charged curse, when Toll resolves, then clear pips only. Last Rites clears the enemy mark and pips. Cut clears only the chosen Mercy. A missed or cancelled cast spends nothing. Death of the last marked foe must leave Kindly Hex, Blood Offering and personal recovery usable.

**GB4** Given a separate Binder in co-op, when one spends a mark, then the other's marks remain. Resolve healing and threat once on the host. Show allied marks on party frames, pips on the reticle target and brief thread flashes on payment. Never draw a persistent web across five players.

## Handoff for both accounts

1. Check [action combat #98](https://github.com/GabeSiggy/Wyrdmark/pull/98) and the latest branch heads before implementation. Start the Captain in an isolated worktree based on the agreed combat revision. Keep aim and held basic sequences. No tab targeting. Use data resources for tuning. Do not overwrite the staged local Playtest or Forge drafts.
2. One account at a time edits the class registry, creation, save keys, bots and network appearance. The second can work independently on Binder ability data proposals, icon studies and visual tests. Coordinate the base before touching shared files. Separate implementation PRs per class.
3. Test the 12 active and two passive slots, held attacks, HUD, solo survival, threat, death, respawn, save/reload, duplicate classes and co-op joins. Clear transient resources on death and encounter reset. Capture actual Godot footage and log outstanding placeholders.
4. Compare ordinary versus reinforced artillery before adding more weapons. Compare Bell versus Last Rites on the same party damage event. Ask whether spending felt like a choice or a tax. Tune from those results before locking costs or cooldowns.
