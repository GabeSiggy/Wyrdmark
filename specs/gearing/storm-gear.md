# Stormcaller gear on Ring Street

Owner direction: make equipped weapons change how you fight and let armor shape the build.
[Guess] Trial four staff looks from main at equal power. Gale rewards quick strings
and chains. Autumn cycles Drench and Tidal Surge. Ash sets up one target before
a heavy Bolt. Last Light trades range for recovery. Light, medium and heavy pieces
can be mixed. Keep spare gear in the bag and support quick comparisons between pulls.

Use the existing Equipment slots, GearStats and gear_changed. Check that each
signature works, a weapon swap drops its special state, mixed armor stacks per
piece and swapping preserves health fraction and cooldowns. Keep legacy modes,
real saves and multiplayer untouched. Only the solo gear launcher supplies items.

## How to play

Run **Stormcaller Gear.cmd** with Godot 4.8 on Windows. It starts on Ring
Street in first person. The gear is disposable. The original comparison in
Play Street Watch.cmd options 7–9 stays available.

Press `[` to cycle weapons and `]` to cycle armor sets between pulls.
Open the bag with B, release the cursor with V and click an item to equip
it. Press V again to aim. The chest piece sets the starting point when
cycling mixed armor. F7 debug tiers bypass worn stats, so return to Worn Gear
or cycle equipment to restore them.

| Staff | Spark range and interval | Play pattern |
| --- | --- | --- |
| Eye of the Gale | 24 m, 0.42 s | Drench a pair, chain Bolt, then finish three Sparks. Chains and third hits each add an extra Static. |
| Still Autumn | 26 m, 0.60 s | Soak a group before Surge for 2.5× damage. Drench takes 3s off the next Surge while it cools down. |
| Saint of Ash | 36 m, 0.78 s | Focus three Sparks on a priority target. Land Bolt on that enemy within 5s to double its first direct hit. |
| The Last Light | 10 m, 0.68 s | Stay close and finish strings to recover 4% max HP and take 2s off Tide Barrier. |

All eight equipped slots start at level 105, for 75% base power. Real item
rolls, including Haste and Stamina, apply on top. Armor adds guard to reduce
incoming damage and shortens spell cooldowns. Haste affects casts and global
recovery separately. The seven armor pieces can be mixed freely.

| Full armor | Guard | Cooldown reduction | Rolls |
| --- | ---: | ---: | --- |
| Mistweave | 2.8% | 17.5% | Haste and Mastery |
| Thornhide | 9.8% | 7% | Crit and Might |
| Breakwater | 19.6% | 0% | Stamina and Versatility |

Guard stacks multiplicatively with existing Versatility mitigation. Swapping
retains health percentage and running cooldowns. Changing staves clears Static,
the Spark sequence and any Ash mark. The stock is local to this trial.
