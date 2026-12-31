# Grief Binder • Godot trial

Owner choice — a hex priestess. Connect allies and enemies. Damage heals, and spenders trigger or consume marks. See design PR #107.

## [Guess] Trial identity and acceptance
I1–10, I12 and I13. Spell-family healer favouring haste and Mastery. Can sustain several allies against a durable enemy. Weak to forced downtime, movement and long sightline breaks. Self Mercy supports solo. No permanent buff, mandatory partner or gear requirement.

- GB1 Mark friendly units with Mercy and opponents with Malice. Black Needle charges only a marked target. A single healing pool divides in proportion to missing health. Other marked attackers get a capped personal return on their own hits.
- GB2 Each caster owns marks. Multiple sources cannot multiply the attacker's return. Exclude overkill. The attacker's local combat processes personal return and each Binder distributes its own healing through normal healing calls. Co-op uses the existing predicted damage and aura snapshots. Live network balance needs review.
- GB3 Toll spends pips while keeping both ends, Last Rites consumes the hostile end, Cut consumes one friendly end. Failed preconditions should not start cooldowns.
- GB4 No target required for Kindly Hex, emergency protection or a blood donation to a hurt ally. Never sacrifice lethal health. Clear marks on death. Store ability tuning in data resources.

Testing — use an isolated profile. Compare the same dummy at one and three pips. Check injured players, the training ally, party frame marks, no-target healing, two casters, death, gear and save/load. No claim of final art or balance.

## Playtest handoff for both accounts
Use a separate extraction of chatgpt/grief-binder with Godot 4.8 stable. Launch Wreck Captain.cmd now offers 1 for Captain, 5 for Binder and 4 for the character menu. It uses the same isolated Captain trial profile. The branch includes #110, based on action combat. Keep both draft changes separate from the main and marsh branches.

| Default | Skill | Try this |
|---|---|---|
| 2 | Kindly Hex | Aim at the sparring partner or face away to heal and link yourself. |
| 3 / 4 | Bitter Hex / Thorn Choir | Curse one enemy or spread marks in a cone. |
| 1 | Black Needle | Hit a cursed enemy. Watch both health bars and its Grief count. |
| 5 | Toll the Bell | Spend up to three pips and leave the curse up. |
| Q | Last Rites | Break the curse for a bigger immediate heal. |
| 6 | Cut the Thread | Break one friendly link to save that ally. |
| G | Thread the Circle | Link a group around the reticle. |
| T / F | Blood Offering / Mourning Veil | Trade life for an injured friend, then guard and heal yourself. |
| R / Shift | Hush / Widows Step | Interrupt or dash. |

[Guess] See data/tuning/grief_binder.tres. Each Binder can hold three curses and any number of friendly links. Both expire in 60 seconds. Needle splits 140% of effective damage among wounded links within 35 m before healing modifiers. Red Return grants other linked attackers 20% personal return, capped at 4% max health per 0.6 seconds before incoming healing modifiers. Offering costs 12% max life. Temporary Stormcaller rig, idle and audio with three floating cards. Revisit through-wall healing, mark readability, party coordination, and real network latency. Compare a full crew to a Captain who just used Keelbreaker.

## GB art • First party test
Gabriel chose a gold-masked oracle with a halo of cards. [Guess] A wine-coloured mantle, violet eyes and seven gold-edged cards. Retain the floating caster animations and staff. Respect alternate headgear and outfits. Check remote and local models together.
