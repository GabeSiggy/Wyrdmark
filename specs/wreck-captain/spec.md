# Wreck Captain • Godot trial

Owner direction supersedes WC1 of [design #107](https://github.com/GabeSiggy/Wyrdmark/pull/107). A tank who empties the crew can be vulnerable enough to need a healer. Solo players may need to slow down between packs. Keep the anchor pull, commanding melee crew and ranged artillery.

I1–3, I8–10, I12–13. A drowned privateer who commands the dead to control firing lanes. Physical tank, prefers durability and haste. Pulls threats off friends, holds chokepoints and struggles against dispersed targets and sustained hits without crew. No permanent group buff.

## [Guess] Playtest contract
- WC1 Given zero crew, damage taken rises and crew orders lock. Taunt and a short fallback guard remain usable. Recruits persist across pulls in one scene. Death or scene change clears transient resources. No free replenishment by waiting.
- WC2 Given a valid aimed pistol hit, load shot. A successful melee sweep recruits once per cast even on a pack. Basic attacks build neither. Sailors strike only a recently attacked enemy within reach and credit the Captain.
- WC3 Given All Hands armed, the next bomb, broadside or guard consumes one sailor. A second press cancels. Keelbreaker spends all sailors on a successful sweep. Hold Fast spends one for mitigation. Both direct orders cancel the armed order.
- WC4 Given a movable foe, pull and taunt. Bosses stay put. Show crew count to peers and danger when empty. Test death, cooldowns, aimed attacks and ammo costs in the Yard.
- WC5 Preserve identity, loadout and appearance on save/reload. Existing IDs and build codes must stay stable.

## [Guess] Review after play
Review the exact values in data/tuning/wreck_captain.tres and data/abilities/wreck_captain. Try the same pull with three sailors, then spend all before a heavy hit. Measure how long recovery takes in solo and whether an ally spots the empty window. Adjust danger before damage. No forced wait timer.

## Launch and tuning notes

Extract a separate checkout of chatgpt/wreck-captain. Run **Launch Wreck Captain.cmd** with Godot 4.8 stable. Menu 1 is free practice, 2 watches a scripted Yard run, 3 records a fresh AVI and 4 opens character selection. In menu 4 create a Wreck Captain to play through the game. Saves live in a separate WyrdmarkCaptainTrial profile. This branch uses action-combat, not the combined local marsh preview. No existing profile should be copied here.

| Default key | Order | Trial effect [Guess] |
| --- | --- | --- |
| 1 | Powder Run | +2 Shot on hit, max 6 |
| 2 | Press Gang | +1 crew on a successful sweep, max 3 |
| 3 | Dead Reckoning | 2 Shot for a delayed bomb. Reinforce to follow the victim |
| 4 | All Hands | Arm or cancel the next reinforcement |
| 5 | Keelbreaker | All sailors add damage, then leave on a hit |
| 6 | Hold Fast | Spend a sailor for 50% mitigation for 4 seconds |
| Q | Black Broadside | Aim at the floor. Spend 4 Shot. Reinforce for a second crossing volley |
| R | Chain Shot | Ranged interrupt |
| Shift | Slip the Line | Dash forward |
| T | Salt Ration | Self-heal, scales with Mastery |
| F | Batten Down | 22% guard, doubled if reinforced |
| G | Weigh Anchor | Taunt, pull non-boss targets |
| Passive | Old Hands | Crew attacks the last damaged nearby enemy |
| Passive | Sea Legs | 8% reduction per sailor |

[Guess] The empty multiplier is 1.25 versus 0.76 at full crew before common mitigation. Losing the last sailor can expose you even while a short guard is running. Solo uses the Knight's Lone Path numbers. The Captain borrows the Knight sword rig, idle clips, armour and sounds with a temporary hat and a new weapon effect. Sailors and cannon battery are procedural placeholders. Barrage is a circle, not a hull simulation. The bomb and anchor use streaks. Crew is represented on remote party frames, not by synchronized sailor models. Check visibility on a real client. No claim of final balance, complete costume art or integrated marsh content.

Follow-up for both accounts — protect the class ID and append-only pool. Test a live healer's view, ranged threat, scene changes, duplicate Captains, anchor collision, and group boss cooldowns. Decide whether a scene transition should restore crew. Keep Binder registry changes separate until this branch is reconciled.

## WC art • First party test
Gabriel chose the barnacle-armoured pirate carrying an anchor. [Guess] Build a salt-encrusted tricorn, a drowned face, ship armour and a double-fluked anchor around the sword rig. Saved alternate items take priority per slot. No hitbox or reach change.
