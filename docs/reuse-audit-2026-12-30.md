# Tool reuse audit • 2026-12-30

The first two candidates worth testing are already in the game. Reject incomplete routes before steering toward the next boss, and compare the existing lightning ribbons before importing an effects runtime.

This is a diagnostic snapshot of [the Knight recording branch](https://github.com/GabeSiggy/Wyrdmark/tree/898e4da3cf89c73fe0648e19e96ac56e0bbda697) at 898e4da, separate from the sandbox baseline. See the [original upstream list and license notes](https://github.com/GabeSiggy/Wyrdmark/blob/898e4da3cf89c73fe0648e19e96ac56e0bbda697/docs/handover/active/reuse-tools.md). Temporary probes used Godot 4.8.stable.official.6b1d9928d, disposable user data and no downloaded code. No gameplay settings changed in the repository.

## Pass 1 • Recast navigation and Jolt

[The assisted Knight run](https://github.com/GabeSiggy/Wyrdmark/pull/147#issuecomment-8213083190) stopped three times. I sampled those positions in fresh copies of the shingle campaign scene, with level and random seed 3604690567 set before scene load. Both Godot Physics and built-in Jolt produced 6,929 navigation vertices and 6,111 polygons. Both returned the following results. A movement probe is a 0.55 m forward Player.test_move at the recorded heading. A ray tests only a point along that direction. Neither recreates the fight, gate state or flood history.

| Approach | WalkMap.path points | End distance from door | Forward capsule | Next test |
| --- | ---: | ---: | --- | --- |
| Senan | 2 | 17.975 m | Blocked | Check which floor the route selects and where the navigable connection ends. |
| Nine | 50 | <0.001 m | Clear | Reproduce immediately after Brannoc and log live blockers and movement locks. |
| Corran | 11 | 0.020 m | Blocked | Test corner advancement against the actual capsule before and after flooding. |

To repeat, query WalkMap.path from each linked coordinate to run.entries[id] in scenes/salt_court.tscn. Record first and last waypoint distances. Cast two-metre forward rays on EnemyBase.LAYER_WORLD at heights 0.12, 0.40, 1.00 and 1.65 m. At Senan all four hit Layout geometry about 0.401 m ahead. At Corran only the lowest ray hit, about 0.394 m ahead.

- **Keep the solver default.** Switching backends did not resolve these probes. Investigate a solver change again if a matched case produces different harmful contacts, missed cover or a measurable cost difference.
- **Reuse WalkMap.** In tests/autotest_city_knight.gd the driver aims at the final goal once it exhausts the waypoint list, including partial routes. Use the existing distance check in scripts/core/walk_map.gd on the computed final point. Handle an empty path separately because can_walk treats it as temporarily passable. Compare the driver's 0.7 m corner threshold with scripts/enemies/walk_path.gd before changing navigation. Require a continuous walk with no door assists to close the issue. Record misses separately from planned teleports.
- **Check width before changing AI.** WalkMap bakes a 0.50 m radius. The Drowned Brute resource sets 0.84 m. Replay corners with the actual body. A path alone does not prove clearance.

## Pass 2 • Reuse the ribbon renderer before Effekseer

In a disposable Node3D scene with a current Camera3D at (1, 1.65, 3), set Settings.data.hit_look in memory, seed 9200, and call Fx.lightning five times in one frame from (0, 2, 0) to (0, 2, -15). Count MeshInstance3D descendants and distinct mesh resources immediately. Check cleanup after 1.5 seconds. Use a new empty parent per style or wait for cleanup. The ribbon path needs an active camera even headless.

| Existing HitLook style | Descendant nodes | Mesh instances | Distinct meshes |
| --- | ---: | ---: | ---: |
| TODAY | 125 | 120 | 120 |
| FLASH | 15 | 15 | 15 |
| OWN_MARKS | 15 | 15 | 15 |

All three cleared the parent. The ribbons used 87.5% fewer mesh instances in this test. That does not measure draw calls, frame time or warning visibility. Compare scripts/core/fx.gd and HitLook.bolt in Forward+ during the same five-player cast and a bronze attack warning on wet stone. Log CPU/GPU frame time, overlap and correct early calls. Keep personal settings. Trial Effekseer only if an identified authoring or performance gap remains and the extension passes export and headless checks.

## Pass 3 • Replacement queue

| Area | Reuse first | When to try a replacement |
| --- | --- | --- |
| Melee and cover | scripts/player/target_selector.gd and scripts/combat/basic_attack.gd. [FP9](https://github.com/GabeSiggy/Wyrdmark/pull/149) reports three solo hits with low aim. Its radius and pivot check cannot establish blade contact. | Compare camera ray, weapon sweep, first blocking world shape and guest damage tick. If repeated misses persist, prototype GoHitHurt-style separation of hit and receiver volumes on one weapon. Reject hits through cover or duplicate damage. |
| Crowds | Log warning, commitment and contact per actor in the existing gallery. Preserve authored Senan timing. | Consider LimboAI for one ordinary pack only if state inspection or overlapping decisions remain hard to diagnose. Measure simultaneous commitments and escape routes first. |
| Forge props | [FD5](https://github.com/GabeSiggy/Wyrdmark/tree/5fe30c6c4f9523a90de87f9084680192e5fc8ff9) caches meshes. tools/creative/workshop.gd redraw rebuilds the actor list. Compare 50, 250 and 1,000 repeated props. | If edits stall, update changed actors only. If rendering stalls, try cell-sized MultiMesh batches in walk mode using scripts/scenery/chain_line.gd as a reference. Require unchanged picking, undo, wall placement and save round trips. |
| Outdoor terrain | tools/creative/ground.gd builds a 91 by 59 grid and regenerates the edited surface. Profile brush latency and mesh rebuilds. | Compare one original hill against Terrain3D in an isolated project if scaling hurts. Preserve stairs, authored structures, navigation and terrain edits. Defer Voxel Tools until a specific design requires editable volumes. |
| Canopy and sightlines | tools/trees/README.md and Sculpt.tree already share EZ Tree bakes across game and editor. | Before introducing another tree pipeline compare seeded silhouettes, distant shimmer, sightlines, draw calls and memory along one fixed walk. |

## Follow-up on FP9

The combined player branch at 2a9e40834d1c3a8a0c2f0c4d3267231e67ced8a1 reproduced the low-aim fix in a disposable Linux Godot 4.8 headless copy. At 60 Hz, keeper_counter with --first-person --knight-contact --low-aim reported three confirmed hits at 4.627 m on ticks 164, 206 and 252 and restored guard. Solo practice only. This measures confirmed strikes, without inferring exact blade volume or host authority.

## Repeat when evidence changes

At the next relevant PR, new upstream version, failed regression or budget overrun, pick the highest-impact unresolved row. State the player-visible problem, exact revision, current implementation and baseline. Test one alternative at a time in a disposable branch. Record the measured difference, remaining uncertainty, owner and rollback. Keep, trial or reject the candidate. If nothing relevant changed, reuse the previous result. Check exact upstream licenses, dependencies, engine support, exported Windows build, dedicated host and removal before shipping a new runtime. Keep art original or documented CC0.
