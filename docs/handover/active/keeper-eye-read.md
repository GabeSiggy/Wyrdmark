# LK11 • ACTIVE • gallery eye-height baseline

2026-12-29. chatgpt/keeper-eye-read from verified sandbox 1c2083bebc03d0c4baf706276055453835cd12a4, after LK9. Separate worktree, unrelated local changes and distributed builds untouched. Draft pending checks. [Requirements](../../../specs/lockkeeper/eye-read.md). The other agent owns player systems, shared audio, networking, HUD, Forge and release. Do not merge.

First precommit reproduction on unchanged attack code. Aim at a stationary Captain (8.2,2.6,-9) from (0,0,-9). At tick 126 the slam aborts against (7.6,3.7,-9.088). No damage. The same target at x=10 takes damage on tick 132. Rail cancellation blocks approval. No motion changes. The trial has no high attack within 8.1 m. Use real floor cone at 3.1 and 8 m.

Run Godot 4.8 with isolated XDG_DATA_HOME, --headless --fixed-fps 60 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --class=wreck_captain --autotest=keeper_eye --view=third. Views level and pitch are eye-height proxies only. Pitch uses synthetic mouse deltas through the player's existing function. No gameplay camera. Cast schedule is controlled, AI selection paused. Reset Senan before each commitment. The timing script measures motion and sound requests, not human recognition or sound at the ear. Use the separate LK9-derived capture job for normal-speed Forward+ playback. Test clock and rendering speed are different.

Next establish the last legal walking starts, record matched clips, note missing views, validate live AI and the party path, then review before polishing. No claim of Steam or user testing.

## First timing evidence • approval blocked

Baseline scene from 1c2083b. Initial five-view harness 53068be. Uncommitted audit extension adds overlap and two peer probes. No runtime edits. Measured on a 60 Hz physics clock. Start is tick 0 just before the first physics update. The same tick requests boss_windup, locks aim and moves the trunk. That is NOT an audible onset, visible recognition or a second aim commitment. Release is the start of strike travel. Contact is actual player damage. End is the last attack update. Recovery is polled from the physics clock but animated on render updates.

| Entry case | Release | First hit | End | Guard at 60 updates/s | Last safe input and direction |
|---|---:|---:|---:|---:|---|
| Upright slam | 99 | 132 | 132 | 189 | 114, strafe toward +Z |
| Sideways slice | 132 | 150 | 175 | 232 | 137, back toward +X |
| Near rail slam | 99 | none | 126 blocked | 183 | invalid control |

Player speed 6.5 m/s. At (10,2.6,-9), test every start in [0, control hit) with actual input and collision. Continuous runs give 115/132 and 138/150 safe starts in order. Last safe starts are 1.900 and 2.283 s after request, 18 and 13 ticks before damage. Starting one tick later fails. No positive margin inferred for a hit hidden on the guest. Do not count an input at the deadline. Recheck with the real eye camera. Sample sizes are software trials, zero humans.

In the normal-clock unforced solo headless run the first key started at 441, recovery ended by 631, Pull the Plug began at 1240, the slice started at 1540 and recovery started by 1716. This one schedule includes a delayed drain hit. It is not a cadence recommendation. Scripted probes deliberately omit AI scheduling. A controlled overlap initializes dry-air accumulation at its threshold and advances existing water and air timers alongside the key. The two extra visual takes use a stationary non-colliding Stormcaller model and a 24-tick input, not a human or live network peer.

### Multiplayer blocker

Two local ENet processes using the real Yard to Sluice transition. The Captain host advanced the key to 1.0. The Stormcaller guest received both damage events (3,564 each) while the rig never advanced above 0.0. Guest held changed, gallery and lateral stayed false. Reproduce before any shared changes. The host alone starts the physics trajectory. The existing windup_key tell includes seconds but omits the gallery solution. A waiting pose alone never drives the guest's key.

Request for networking owner only. Reuse the current reliable tell at host commitment. Carry an attack identifier, host start tick, variant, facing and saved local destination, plus extension, handle height, half arc and edge direction for a slice. Use seconds and sweep duration for phase. Send the same identifier and terminal phase on release or cancellation. A guest plays visual poses only and ignores stale finish events. No second hit query. Agree on a shared clock mapping before compensating for latency. No new RPC or shared edits in this PR.

### Reproduction

Use fresh user data per process, the original sandbox project and Godot 4.8. Command examples for Bash follow.

    trial=(res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --class=wreck_captain)
    XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 "${trial[@]}" --autotest=keeper_walk --air
    XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 "${trial[@]}" --autotest=keeper_walk --air --slice
    XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 "${trial[@]}" --autotest=keeper_walk --place=rail --still
    XDG_DATA_HOME="$(mktemp -d)" godot --headless "${trial[@]}" --autotest=keeper_eye --view=live
    XDG_DATA_HOME="$(mktemp -d)" godot --headless -- --port=24873 --autotest=keeper_peers --name=Host --class=wreck_captain --host &
    sleep 3
    XDG_DATA_HOME="$(mktemp -d)" godot --headless -- --port=24873 --autotest=keeper_peers --name=Guest --class=stormcaller --join=127.0.0.1

Guest exit 3 records the baseline failure. Use --continuous for held movement. Use --from-tick and --to-tick for boundary reruns. The walk script resets residual air motion between trials. Earlier exploratory floor data with shifted starts must be discarded.
