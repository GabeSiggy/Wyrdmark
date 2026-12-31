# Street Watch • integration handover

Run Play Street Watch.cmd with Godot 4.8 stable. Option 1 puts a disposable solo Knight on Ring Street. Option 2 preselects Street Watch at the Salt Court start window. In normal play the host checks Street Watch there. Use matching revisions. Leave it unchecked for the original route.

## Trial assumptions

The streets are mandatory inside the variant. The party can split up. Follow the signs and hold each courtyard in order (Keel southwest, Bell northwest, Crown northeast). A wrong visit preserves progress. Three seals open the middle boss gates together. Ten extra packs use existing party scaling. The Bell Warden is optional to kill. Break sight in the side lanes or bait the cleave and attack during recovery. Its health and armor are provisional pending geared group runs.

## Verification

Run `LOGS=/tmp/watch-check JOBS=3 bash tests/check.sh street-watch watch-routes coop-watch`. These check scripted progression, street connectivity including detours with a blocked section, and two local ENet peers sharing activations. Route sampling does not measure a human clear time. Check human navigation, patrol pressure, late joins and Steam in a separate playtest.

## Integration

Keep the newer Lockkeeper motion. The earlier rail trial in #130 had excessive arm extension. To inspect its implementation without changing the working tree run `git diff 1c2083b d005f43284968abbfccb7c4060f2b583c849567a -- scripts/bosses/salt_court/lockkeeper.gd scripts/models/lockkeeper/keeper.gd tests/autotest_lockkeeper.gd`. The original trial notes and eye diagnostics remain for comparison. Forge uses the newer arena edits. The test list combines Forge and first-person checks.
