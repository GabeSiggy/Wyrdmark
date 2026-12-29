# LK17 • REVIEW • Drowned Brute

Gabe asked for a distinctive priority enemy in B, first-person footage and a comparison with Darktide and open-source combat examples. [Spec and assumptions](../../../specs/lockkeeper/brute.md). Branch chatgpt/keeper-brute stacks on #139 at 32cb753b33b51ad8c9771bf42d5e375b985de245, including #132, #133 and #137. Draft to chatgpt/sandbox at 1c2083bebc03d0c4baf706276055453835cd12a4. Preserve #136 separately on integration. No merge. Shared camera, net, HUD, engine, campaign and A unchanged.

Reproduce with Godot 4.8 and a fresh XDG_DATA_HOME on the isolated FP1 overlay from .github/workflows/keeper-brute.yml (1e8e6245a8a052f4936ca94459e581a0206f4c69). Replace --focus with --bypass for the identical approach without pistol use. Replace the test flags with --autotest=lockkeeper --practice for manual play. Add --no-brute for LK16. Omit --first-person if using the branch without the FP1 overlay.

    godot --headless --fixed-fps 15 res://scenes/salt_court_trial.tscn -- --first-person --room=senan --lockkeeper --channel-keeper --class=wreck_captain --autotest=brute --focus

The first scheduled trigger at tick 92 left the Brute alive after two hits. Starting at tick 70 fit a third real shot before travel. No changes to player timing.

## Results

[Draft #140](https://github.com/GabeSiggy/Wyrdmark/pull/140) • [FP1 recordings and clock logs](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52619466929) • [run comparison and open-source references](../../../specs/lockkeeper/run-review.md). Verified gameplay 01615255e39a705360ad779c461d7acd58630de2.

- Both local FP1 choices passed at 15 and 60 fixed fps. Staged start, shortened initial wait, Seed 91027, Wreck Captain, 70° vertical FOV. The solo focus shot sequence is specific to this loadout. Ordinary damage rolls and party scaling still apply. Older solo two-body comparison passed with --autotest=thralls_wake --no-brute. Six-body preview with --packed-preview saw six Thralls plus the Brute and seven wakes.
- Third person. Run the trial above without --first-person at --fixed-fps 60 with --autotest=brute_edges, thralls_edges, thrall_focus, thralls_wake, keeper_kneel and channel_keeper separately. All passed. The edge test checks a hit of 100 becomes 25, protection falls outside 12 m, 100 damage returns after death, two seconds of stagger expire and reset clears ownership. Some solo probes still logged ObjectDB or resource warnings at shutdown.
- Repeat [LK15 local network steps](keeper-thralls.md) using the LK17 FP1 overlay and updated tests/autotest_thralls_party.gd plus tests/autotest_kneel_party.gd. One scripted two-player and one five-player ENet run passed. Every peer observed a Brute and ward, four or seven carriers respectively and zero remaining Thralls. The host confirmed distinct melee hits by all Captains. Five-player hits spanned 3.56 to 1.88 seconds remaining. Staged plate and wheel positions. This tested bypass in local co-op. No real Steam, cross-class or human timing result.

## Recorded comparison

The two scripted FP1 movies passed on Forward+ software Vulkan. Normal game time at 15 capture frames per second, 1600×900 with 800×450 world rendering. No hardware performance inference. At tick 70 the first pistol shot was 12.80 m away. The next landed at 8.18 m and the third at 3.51 m on tick 253. Two Thralls were staggered at tick 300. Both runs reversed at 545 and landed Press Gang with 1.53 s left.

| Solo run | Swept | HP at tick 600 out of 12,000 | Damage taken |
| --- | --- | --- | --- |
| Focus | 2 | 11,917.50 | 82.50 |
| Bypass | 3 | 11,381.25 | 618.75 |

One matched pair. Damage includes the Brute's own attacks, so the difference does not isolate the ward. The helmet and raised bell read in the close view. The gold links pass behind bodies and the Captain’s weapon. Next, try with an ally between the viewer and the Brute. Ask players what the links mean before explaining. Check whether they can still see the key and swap wheel duty. Keep one Brute pending that review.

Full local regression at the gameplay SHA passed with JOBS=5 LOGS=/tmp/brchecks bash tests/check.sh. All 125 entries passed, including 2,474 unit assertions, lockkeeper, lockkeeper-reverse, lockkeeper-live, salt-senan, salt-senan-three and 15 co-op runs. The follow-up adds the separately run brute_edges test and notes only. Verify CI on the exact PR head before integration.
