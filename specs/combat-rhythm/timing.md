# What happens between two clicks

Godot 4.8, sandbox 1c2083b, default class looks. This is a resource and clip audit, not a latency measurement. 124 records include 28 passives, Unquiet Rest (automatic even though in an ultimate slot), the Balance Stone trial button and the outgoing Binder. Of 96 non-passive records, 60 use the global cooldown. Of 36 outside it, one is automatic. Thirty have only the GCD as their timer. All Hands can be toggled with crew without either timer and does no damage itself.

Run from a clean imported source checkout with isolated saves. Check the exit code, AUDITED total and any script errors before replacing tables.

    XDG_DATA_HOME="$(mktemp -d)" godot --headless -- --autotest=rhythm > /tmp/rhythm.log 2>&1
    sed -n 's/^REPORT *//p' /tmp/rhythm.log

## Reading every row

- All times are seconds. Pairs are default and an illustrative +20% haste, not a measured player loadout. Compute actual h from CombatTuning.haste plus GearStats.stat("Haste") / 100 × 0.022. GCD = max(0.75, 1.5 / (1+h)). Off ignores it. Cast = base / (1+h). On cast start the global clock runs. On successful execution the individual clock starts. The earliest start-to-start repeat is max(GCD, cast + CD), before frame rounding, procs and target, movement, resource or pattern checks. A zero CD is not evidence of unlimited uses.
- A single queued index can wait through the last 0.5 s of the longest relevant timer. Another eligible press replaces it. A ready off-GCD instant can execute during a cast. The queue does not shorten cooldowns. Admin No cooldowns suppresses individual timers, not the GCD. Verify admin status before timing a run.
- Read the cast column as the normal dispatch time from accepted input. Direct hits apply during execution, before ability_used requests the motion. An instant attack can therefore register before the weapon visibly moves. Buffs, summons, heals and zones dispatch at that point too. A zone tick, pet attack or dot is a separate event, not a second button use. The table does not measure every secondary hit, server arrival, or first visible contact frame.
- Motion lists the available one-shot lengths from ClassModel.action_for and AnimationPlayer for the default stance. Upper-body fade in 0.05, fade out 0.35. Weapon swing is requested for 62% of the clip. No general post-clip input lock. An ability can replace an ongoing basic or another action. A held attack waits through casting, queuing, ground aim, dash, control loss and input/menu restrictions. After execution it waits at least 0.35 s and respects its own timer, not the remaining GCD. All listed clips over 0.35 s can still be playing then. A visual tail is not protected recovery.
- Lightning Bolt is instant at full Static. Stormborn reduces the ultimate timer, Riptide can reduce Downpour and Slipstream can reduce movement cooldowns. Skyspear can schedule Returning Bolt. Grave Javelin can refund Chains once. Hungering Blade resets and clears Leeching Strike, which otherwise uses 8 s or 6 s at the Balance Stone. Turn the Scale is trial-only. Unquiet Rest uses the lethal proc timer from Knight tuning. Dead Reckoning blasts after 1.10 s. Broadside fires after 0.45 s and again at 0.90 s if reinforced. Do not infer direct damage from a zero cast column.
- Trace through scripts/combat/class_combat.gd, basic_attack.gd, cooldown_tracker.gd, the class implementations, scripts/items/gear_stats.gd, scripts/player/player.gd and scripts/models/class_model.gd. Tuning lives under data/tuning and data/abilities. Clip length is not wall-clock playback under blends.

## Held attacks

With a continuous target and no abilities, raw three-hit damage divided by three intervals gives the following theoretical rates. They exclude misses, gear, crits, network latency and frame rounding. The current basic spends its timer even on a miss and resets the chain after 1.55 s or a target change.

| Class | Current interval | Raw damage/s | Proposed interval [Guess] | Raw three-hit budget at same rate |
|---|---:|---:|---:|---:|
| Knight | 0.68 | 149.51 | 1.50 | 672.79 |
| Stormcaller | 0.62 | 174.73 | 1.25 | 655.24 |
| Seer | 0.72 | 118.06 | 1.35 | 478.13 |
| Captain | 0.68 | 149.51 | 1.05 | 470.96 |
| Binder (retiring) | 0.62 | 174.73 | unchanged | 325 |

These budgets are comparators, not shipped buffs. Longer intervals need a reset window longer than a full beat plus scheduling slack. Measure mixed play too. A Knight using a 1.5 s beat has only 50 ms left on the old reset. Deferring one hit for a spender could permanently hide the finisher.

## Barrow Knight

| Ability | Slot | GCD | CD | Cast | Earliest repeat | Motion and seconds |
|---|---|---|---|---|---|---|
| Barrow Chains | movement | off | 20.00 | 0.00/0.00 | 20.00/20.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Barrow Cleave | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Barrow Lantern | flex | 1.50/1.25 | 20.00 | 0.00/0.00 | 20.00/20.00 | slam 0.800 |
| Barrow Verdict | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Bloodsworn | passive | — | — | — | — | proc |
| Bone Armor | passive | — | — | — | — | proc |
| Bone Wall | guard | off | 90.00 | 0.00/0.00 | 90.00/90.00 | guard 0.733 |
| Bonewhirl | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | guard 0.733 |
| Cairn Slam | flex | 1.50/1.25 | 10.00 | 0.00/0.00 | 10.00/10.00 | guard 0.733 |
| Chill of the Mound | passive | — | — | — | — | proc |
| Cold Iron | passive | — | — | — | — | proc |
| Crown of the Barrow King | ultimate | off | 180.00 | 0.00/0.00 | 180.00/180.00 | guard 0.733 |
| Curse of the Grave | passive | — | — | — | — | proc |
| Deathless Charge | movement | off | 15.00 | 0.00/0.00 | 15.00/15.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Death's Toll | guard | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | guard 0.733 |
| Grave Bargain | flex | off | 20.00 | 0.00/0.00 | 20.00/20.00 | guard 0.733 |
| Grave Call | role | off | 8.00 | 0.00/0.00 | 8.00/8.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Grave Javelin | core | 1.50/1.25 | 6.00 | 0.00/0.00 | 6.00/6.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Grave Volley | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Grave Warcry | passive | — | — | — | — | proc |
| Gravebound | passive | — | — | — | — | proc |
| Headsman's Due | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Hollow Bash | interrupt | off | 15.00 | 0.00/0.00 | 15.00/15.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Hungering Blade | flex | off | 45.00 | 0.00/0.00 | 45.00/45.00 | guard 0.733 |
| Leeching Strike | core | 1.50/1.25 | 8.00 | 0.00/0.00 | 8.00/8.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Long Shackle | passive | — | — | — | — | proc |
| Marrow Rend | core | 1.50/1.25 | 6.00 | 0.00/0.00 | 6.00/6.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Raise Thrall | flex | 1.50/1.25 | 120.00 | 0.00/0.00 | 120.00/120.00 | guard 0.733 |
| Rot Field | flex | 1.50/1.25 | 15.00 | 0.00/0.00 | 15.00/15.00 | slam 0.800 |
| Shroud of the Barrow | guard | off | 60.00 | 0.00/0.00 | 60.00/60.00 | guard 0.733 |
| Turn the Scale | flex | off | 20.00 | 0.00/0.00 | 20.00/20.00 | guard 0.733 |
| Unquiet Rest | ultimate | automatic | 180.00 | — | lethal only | proc |
| Wight's Grasp | flex | 1.50/1.25 | 30.00 | 0.00/0.00 | 30.00/30.00 | guard 0.733 |

## Grief Binder

| Ability | Slot | GCD | CD | Cast | Earliest repeat | Motion and seconds |
|---|---|---|---|---|---|---|
| Bitter Hex | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Black Needle | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Blood Offering | role | off | 8.00 | 0.00/0.00 | 8.00/8.00 | guard 0.733 |
| Cut the Thread | spender | 1.50/1.25 | 9.00 | 0.00/0.00 | 9.00/9.00 | hurl 0.567, thrust 0.533 |
| Hush | interrupt | off | 14.00 | 0.00/0.00 | 14.00/14.00 | hurl 0.567, thrust 0.533 |
| Kindly Hex | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Last Rites | ultimate | 1.50/1.25 | 20.00 | 0.00/0.00 | 20.00/20.00 | hurl 0.567, thrust 0.533 |
| Mourning Veil | guard | off | 24.00 | 0.00/0.00 | 24.00/24.00 | guard 0.733 |
| Red Return | passive | — | — | — | — | proc |
| Shared Sorrow | passive | — | — | — | — | proc |
| Thorn Choir | flex | 1.50/1.25 | 7.00 | 0.00/0.00 | 7.00/7.00 | hurl 0.567, thrust 0.533 |
| Thread the Circle | flex | 1.50/1.25 | 7.00 | 0.00/0.00 | 7.00/7.00 | slam 0.733 |
| Toll the Bell | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Widows Step | movement | off | 11.00 | 0.00/0.00 | 11.00/11.00 | guard 0.733 |

## Ogham Seer

| Ability | Slot | GCD | CD | Cast | Earliest repeat | Motion and seconds |
|---|---|---|---|---|---|---|
| Barkskin Ward | guard | off | 90.00 | 0.00/0.00 | 90.00/90.00 | guard 0.733 |
| Birch Blessing | passive | — | — | — | — | proc |
| Blackthorn Staff | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | sling 0.667, throw 0.533 |
| Cairn Burst | flex | off | 12.00 | 0.00/0.00 | 12.00/12.00 | guard 0.733 |
| Deep Pouch | passive | — | — | — | — | proc |
| Dust Scatter | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | sling 0.667, throw 0.533 |
| Elder Grove | passive | — | — | — | — | proc |
| Gravel Storm | flex | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | sling 0.667, throw 0.533 |
| Grind | flex | off | 1.00 | 0.00/0.00 | 1.00/1.00 | guard 0.733 |
| Grove Circle | ultimate | 1.50/1.25 | 120.00 | 0.00/0.00 | 120.00/120.00 | guard 0.733 |
| Hawthorn Hedge | guard | 1.50/1.25 | 45.00 | 0.00/0.00 | 45.00/45.00 | slam 0.733 |
| Hawthorn Hex | passive | — | — | — | — | proc |
| Ley Line | passive | — | — | — | — | proc |
| Menhir Shot | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | sling 0.667, throw 0.533 |
| Pebble Shot | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | sling 0.667, throw 0.533 |
| Raise Ogham Stone | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | slam 0.733 |
| Return from the Mound | role | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | guard 0.733 |
| Root Sweep | flex | 1.50/1.25 | 12.00 | 0.00/0.00 | 12.00/12.00 | guard 0.733 |
| Rootbind | flex | 1.50/1.25 | 20.00 | 0.00/0.00 | 20.00/20.00 | sling 0.667, throw 0.533 |
| Rowan Ward | guard | 1.50/1.25 | 10.00 | 0.00/0.00 | 10.00/10.00 | guard 0.733 |
| Rowan's Shelter | passive | — | — | — | — | proc |
| Sacred Grove | ultimate | off | 180.00 | 0.00/0.00 | 180.00/180.00 | guard 0.733 |
| Sap Blessing | passive | — | — | — | — | proc |
| Seed Pebble | core | 1.50/1.25 | 6.00 | 0.00/0.00 | 6.00/6.00 | sling 0.667, throw 0.533 |
| Stonehide | passive | — | — | — | — | proc |
| Stone's Silence | interrupt | off | 15.00 | 0.00/0.00 | 15.00/15.00 | sling 0.667, throw 0.533 |
| Swift Sling | passive | — | — | — | — | proc |
| Thorn Sling | core | 1.50/1.25 | 8.00 | 0.00/0.00 | 8.00/8.00 | sling 0.667, throw 0.533 |
| Thornquake | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | guard 0.733 |
| Walking Grove | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | guard 0.733 |
| Wayfinder Stone | movement | off | 30.00 | 0.00/0.00 | 30.00/30.00 | guard 0.733 |
| Willow Step | movement | off | 15.00 | 0.00/0.00 | 15.00/15.00 | guard 0.733 |

## Stormcaller

| Ability | Slot | GCD | CD | Cast | Earliest repeat | Motion and seconds |
|---|---|---|---|---|---|---|
| Ball Lightning | flex | 1.50/1.25 | 25.00 | 0.00/0.00 | 25.00/25.00 | hurl 0.567, thrust 0.533 |
| Breaker | flex | 1.50/1.25 | 10.00 | 0.00/0.00 | 10.00/10.00 | guard 0.733 |
| Brine Lance | flex | 1.50/1.25 | 10.00 | 0.00/0.00 | 10.00/10.00 | hurl 0.567, thrust 0.533 |
| Call the Thunderhead | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Conductor | passive | — | — | — | — | proc |
| Downpour | flex | 1.50/1.25 | 20.00 | 0.00/0.00 | 20.00/20.00 | slam 0.733 |
| Drench | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Fog Bank | guard | off | 120.00 | 0.00/0.00 | 120.00/120.00 | guard 0.733 |
| Gale Runner | passive | — | — | — | — | proc |
| Hammerfall | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Hanging Storm | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Lightning Bolt | core | 1.50/1.25 | 0.00 | 2.00/1.67 | 2.00/1.67 | hurl 0.567, thrust 0.533 |
| Maelstrom | ultimate | off | 120.00 | 0.00/0.00 | 120.00/120.00 | guard 0.733 |
| Rain Ward | guard | off | 90.00 | 0.00/0.00 | 90.00/90.00 | guard 0.733 |
| Riptide | movement | off | 15.00 | 0.00/0.00 | 15.00/15.00 | guard 0.733 |
| Skyspear | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Squall Hex | passive | — | — | — | — | proc |
| Squall Step | movement | off | 15.00 | 0.00/0.00 | 15.00/15.00 | hurl 0.567, thrust 0.533 |
| Static | passive | — | — | — | — | proc |
| Static Arc | core | 1.50/1.25 | 6.00 | 0.00/0.00 | 6.00/6.00 | hurl 0.567, thrust 0.533 |
| Storm Mantle | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | guard 0.733 |
| Stormborn | passive | — | — | — | — | proc |
| Stormcharged Skin | passive | — | — | — | — | proc |
| Thunder Fist | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | hurl 0.567, thrust 0.533 |
| Thunderbird Form | ultimate | off | 180.00 | 0.00/0.00 | 180.00/180.00 | guard 0.733 |
| Thunderclap | interrupt | off | 15.00 | 0.00/0.00 | 15.00/15.00 | hurl 0.567, thrust 0.533 |
| Tidal Surge | flex | 1.50/1.25 | 12.00 | 0.00/0.00 | 12.00/12.00 | hurl 0.567, thrust 0.533 |
| Tide Barrier | guard | 1.50/1.25 | 30.00 | 0.00/0.00 | 30.00/30.00 | guard 0.733 |
| Tidecaller | passive | — | — | — | — | proc |
| Undertow | flex | 1.50/1.25 | 30.00 | 0.00/0.00 | 30.00/30.00 | hurl 0.567, thrust 0.533 |
| Waterspout | flex | 1.50/1.25 | 45.00 | 0.00/0.00 | 45.00/45.00 | hurl 0.567, thrust 0.533 |

## Wreck Captain

| Ability | Slot | GCD | CD | Cast | Earliest repeat | Motion and seconds |
|---|---|---|---|---|---|---|
| All Hands | flex | off | 0.00 | 0.00/0.00 | 0.00/0.00 | guard 0.733 |
| Batten Down | guard | off | 24.00 | 0.00/0.00 | 24.00/24.00 | guard 0.733 |
| Black Broadside | ultimate | 1.50/1.25 | 12.00 | 0.00/0.00 | 12.00/12.00 | slam 0.800 |
| Chain Shot | interrupt | off | 14.00 | 0.00/0.00 | 14.00/14.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Dead Reckoning | spender | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Hold Fast | guard | off | 16.00 | 0.00/0.00 | 16.00/16.00 | guard 0.733 |
| Keelbreaker | spender | 1.50/1.25 | 6.00 | 0.00/0.00 | 6.00/6.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Old Hands | passive | — | — | — | — | proc |
| Powder Run | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Press Gang | core | 1.50/1.25 | 0.00 | 0.00/0.00 | 1.50/1.25 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
| Salt Ration | guard | off | 32.00 | 0.00/0.00 | 32.00/32.00 | guard 0.733 |
| Sea Legs | passive | — | — | — | — | proc |
| Slip the Line | movement | off | 10.00 | 0.00/0.00 | 10.00/10.00 | guard 0.733 |
| Weigh Anchor | role | off | 8.00 | 0.00/0.00 | 8.00/8.00 | swing_a 0.667, swing_b 0.667, swing_c 0.733 |
