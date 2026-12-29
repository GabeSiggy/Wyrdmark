# Combat rhythm • design review

[Godot audit and all ability timings](timing.md) • [Scope](spec.md)

## What to borrow

These are historical design examples. No timing below is claimed to be a measured current value in another game. The last column gives Wyrdmark proposals [Guess].

| Reference and evidence | What the example shows | Experiment here |
|---|---|---|
| World of Warcraft [swing fix](https://worldofwarcraft.blizzard.com/en-us/news/23164374/) and [Iron Tide](https://worldofwarcraft.blizzard.com/en-us/news/15682579/) | Stopping and resetting an auto timer interact with committed attacks. Haste can affect a shared lock and a named subset of abilities independently. | Track inputs, permitted execution, hit and return separately. Hold a ready basic behind an active technique, consume at most one on release, never bank a burst. Keep haste out of defensive cooldowns initially. |
| Fellowship [dungeon format](https://store.steampowered.com/app/2352620/) and [season notes](https://steamcommunity.com/games/2352620/announcements/detail/671746315771710631) | Party dungeon runs give context to rotations. A builder can briefly accelerate a particular follow-up. | Test the Captain across two packs and a boss without refilling crew. Compare arrivals with and without an available guard. Make a bonus visible on the affected button. Do not accelerate every action for one proc. |
| ESO [Update 35 adjustments](https://forums.elderscrollsonline.com/en/discussion/615168/additional-combat-changes-for-update-35) | The developers explicitly considered accidental partial heavy attacks and the danger of making medium weaving optimal. | Hold to fill gaps. Test perfect weaving against simple hold. Avoid rewarding animation clipping, and never require a partial hold for optimal healing. |
| Black Desert [transition fixes](https://www.naeu.playblackdesert.com/en-us/News/Detail?countryType=en-us&groupContentNo=9944) | Specific transitions into named follow-ups were improved. This is evidence about feel, not a description of their engine. | Author the exit from each weapon side into the next attack, guard and dodge. Preserve lead shoulder and grip. Test slow-motion clips for pose reversals, then judge at real speed. |
| Elden Ring [1.04](https://en.bandainamcoent.eu/elden-ring/news/elden-ring-patch-notes-104) | Colossal weapon attack speed and recovery were adjusted separately. | Keep load and settle visible. Accelerate through contact. Let defense interrupt the tail. A uniform playback slowdown would also slow the hit. |
| Guild Wars 2 developer-hosted community wiki [chain](https://wiki.guildwars2.com/wiki/Chain_skill) and [combat](https://wiki.guildwars2.com/wiki/Combat_mode) | A sequence can occupy one slot and advance on successful contact. Active utility can break the sequence. | Give each weapon a recognizable third beat, preserve the Captain's crew decisions, reset on a true miss or target change. Buffer a defensive input even if that forfeits the finisher. Keep the new healer's resource loop with its owner. |
| Destiny 2 [9.7.0](https://www.bungie.net/7/en/News/Article/destiny_update_9_7_0) | A hazard's damaging span was aligned to the visible emergence and disappearance of spikes. | Align the water cut, metal sound and damage with the key. Mist may linger after the hit. A return through spray must not look like a live blade. |
| Santa Monica Studio [Valkyrie encounters](https://blog.playstation.com/archive/2019/02/01/how-god-of-wars-nine-epic-valkyrie-boss-battles-were-created) | Different attacks elicit different player responses. | Apply pressure by asking different questions. Sidestep a locked slam, withdraw from the rail for a sweep. Count decisions per minute and valid punish windows instead of speeding up the warnings. |

## Combat timing proposal [Guess]

Hold the GCD at 1.5 for the first A/B. Keep the same gear, encounter, camera and input sequence. Compare isolated basics, one builder per GCD, mixed rotation with held fire, then interrupt a wind-up. Change one variable between runs. Check median and worst accepted-input-to-contact, visible weapon interruptions, held share of damage, and missed defenses on host and guest. A longer interval cannot fix an early damage event by itself.

| Purpose | First review band in seconds | Guardrail |
|---|---|---|
| Resource builder | GCD only | Always leave a legal fallback |
| Rotational payoff | 4–10 or meaningful resource gate | Avoid a second timer when cost already limits use |
| Short utility, movement, interrupt | 8–20 | Off-GCD if missing the reaction would be unfair |
| Medium damage | 15–30 | Must create a real choice of target or timing |
| Signature or major guard | 30–90 | Compare with actual pack spacing and unprotected tank time |
| Long ultimate | 90–180 | Verify it can be used in a typical run |

Black Broadside is tagged ultimate but its 12 s artillery role is important to the Captain. Leave it intact for the first trial. Check how often All Hands toggles by accident before adding any debounce. Leave the outgoing Binder alone. Coordinate new healer, shared rig and movement work through the handoff.

## Godot implementation plan [Guess]

1. Existing [AnimationTree](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html) already filters the upper body. Keep the lower locomotion layer owned by the grounding agent. Add short additive chest and clavicle recoil over a reference pose only after agreement. Load hips into the supporting leg, turn torso, drive the weapon, decelerate through guard. For spells gather toward the staff, release from its tip, then recoil. Give healing an open palm, lightning a sharp extension, summoning an upward draw and guard a braced cross.
2. Author launch, contact and free-to-blend [method keys](https://docs.godotengine.org/en/stable/tutorials/animation/animation_track_types.html) for preview and effects. Gameplay owns one attack sequence and one authoritative contact time. Cancel before release on stun or dodge, invalidate stale callbacks on death, and never roll back applied damage on a canceled tail. Recheck reach and line of sight at contact. A ready defensive must not wait for the queue.
3. Use a bounded [skeleton modifier](https://docs.godotengine.org/en/stable/classes/class_skeletonmodifier3d.html) for off-hand IK after the authored pose. Use the weapon socket as the target and a stable elbow pole. Senan already solves arms procedurally. Warp the reach within tested limits before wind-up, then freeze the target. Keep physics in charge of displacement. Extract root motion only to propose collision-tested movement. Defer motion matching until clips cover start, stop, pivot and weapon-side transitions. Sparse search data would pick unstable poses.
4. The game currently mirrors a motion name. For a future shared protocol agree on sequence number, action, start tick, contact tick and cancellation before changing either peer. Remote clients seek to the right phase, drop duplicates and never award a second hit. Compare contact against host health changes with latency. Test local weapon-only hit-stop on confirmed heavy impacts. Never freeze the global clock, network or dodge input.
5. For the Sluice keep the warning audible against the new water. Try a low iron scrape and lateral shoulder drop for the slice, a rising ring and planted foot for the slam. Trigger ripples on water, grit on stone. Batch short-lived effects and compare draw calls and frame times with five players before adding more. Avoid extra emissive edges.
