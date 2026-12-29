# LK16 • REVIEW • Wet surfaces, undertow and focused Thrall plates

Gabe asked for the [three presentation changes](../../../specs/lockkeeper/wake.md) and matching FP1 footage. Branch chatgpt/keeper-wake on #137 at 96193840b44d08a3d9e4128a1dd103850d8f2bfd, including #132 and #133. Target chatgpt/sandbox at 1c2083bebc03d0c4baf706276055453835cd12a4. Preserve #136 guest playback during integration. No merge. No edits to shared HUD, shaders, FX, camera, player, network or campaign.

Run the following on this branch with fresh XDG_DATA_HOME. Add --packed-preview to preview a full party’s six bodies under solo rules. For FP1 overlay the files in .github/workflows/keeper-wake.yml on 1e8e6245a8a052f4936ca94459e581a0206f4c69 and add --first-person after the separator. For interactive practice replace test and counter flags with --autotest=lockkeeper --practice.

    godot --headless --fixed-fps 15 res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --channel-keeper --class=wreck_captain --autotest=thralls_wake --counter-melee

Prepublication Godot 4.8 FP1 probes passed at both counts. Initially three labels flashed on spawn. The trial now hides names and bars on ready before selecting a visible focus each frame. Six-body test found one name, one bar, six toned-down skins and six wakes. See verified results below.

## Local verification

[Draft #139](https://github.com/GabeSiggy/Wyrdmark/pull/139) • [Forward+ capture](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52612588975) • last verified gameplay e7e3f77532577369fba2c43eb80a060f427e9381.

- The first six-body probe measured three plates during the spawn frame. The registration pass now hides both parts at ready time before local focus selection. Both FP1 density tests passed with at most one name and one health bar. A dedicated --autotest=thrall_focus probe at 60 Hz on FP1 verifies reticle over selection, selection fallback, near scaling, unrelated Strangler health, status and reset. Copy that test too for the overlay. The revised trial needs no shared hook. Ask the HUD owner to review before wider use.
- Third-person --fixed-fps 60 passed for --autotest=thralls_edges, thralls_wake, keeper_kneel and channel_keeper on the same gallery. Some solo headless probes still logged ObjectDB and resource warnings on quit.
- Repeated the [LK15 local ENet commands](keeper-thralls.md) once for two players and once for five on the FP1 overlay. Copy tests/autotest_kneel_party.gd and tests/autotest_thralls_party.gd as well. All peers tracked three or six carriers respectively then zero remaining enemies. All Captains hit during the kneel. Five-player strikes landed with 3.60 to 1.88 s left. Staged starts, local headless clients. No claim about real Steam, mixed classes, human readability or hardware frame rate.

Both recordings succeeded in Godot 4.8 Forward+ with software Vulkan at 1600×900, half-scale 3D and 15 fps normal playback. Same scripted Wreck Captain route and FP1 camera, vertical 70°, seed 91027. Two solo Thralls and a separate solo six-body count preview. Both hit Press Gang at 4.86 m with 1.4 s left. The logged positions, health, wash and counter samples for the six-body take matched LK15. See the linked run's Undertow-solo and Undertow-crowd artifacts for video and clock text while retained. Review at 7.4 and 8.2 seconds.

Owner review points: the Thralls remain dark in shadow. Focus applies only to their overhead names and bars. The reticle HUD and large anchor remain unchanged. This is an animated water surface and spray effect with no gameplay fluid simulation. Check whether to keep a single label in crowded third-person views. No shared hook needed for this trial.

Local JOBS=5 LOGS=/tmp/wchecks bash tests/check.sh passed 125/125 at the gameplay SHA above, including 2,474 unit checks, health-bars, all three Lockkeeper checks, salt-senan, salt-senan-three and both full co-op city halves. The follow-up commit adds only the standalone focus test, its UID and this checkpoint. See the PR for latest CI.
