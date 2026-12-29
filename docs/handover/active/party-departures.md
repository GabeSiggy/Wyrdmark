# Party departures · REVIEW · P0 Day 1

N7 and N26 in specs/online-coop/spec.md. Branch chatgpt/party-departures from chatgpt/sandbox 1c2083b. Independent of #134. The director needs reliable parties before accepting first person play.

## PR #135 · N6, N7, N26, N35

Godot 4.8 stable 6b1d9928d on Windows loopback. Runtime f648f303efaef696ead25cfbcb394be20f411bd4 tested independently of #134. An ENet guest asks the host to remove its own connection before closing. The host removes that peer from routing before publishing the updated roster. A guest waits up to two seconds for the host. An interrupted connection still follows immediate cleanup. The Steam peer retains its own disconnect path. All builds need matching wyrdmark-coop-24 because the RPC set changed.

- 2,474 unit checks passed including the fake Steam cases. No signed-in Steam test.
- Both five-player campaign halves passed with zero packet send errors. Run bash tests/coop_test.sh salt and repeat with salt2. The launcher now fails on this packet error even when gameplay assertions pass.
- bash tests/coop_test.sh exit passed guest departure, rejoining, party return to town and host shutdown.
- bash tests/departures.sh --city passed three five-player groups. All 15 processes saw the other four players before exits. The host paused for grouped departures, then a separate group left in order. A third group lost one guest without the handshake before the others left in order. No engine errors. The abrupt case bypasses the handshake by closing the peer. It does not simulate physical internet loss.
- The test launcher at 4ff5f6a separates the default and --city ports after an overlapping test could not bind. The Yard rerun exposed a race when a guest joined and another dropped in one poll. Test e5eb312 now waits for confirmation from every guest, as the dungeon test already did. All three Yard groups passed on rerun. No runtime change. Full GitHub checks and real Steam validation remain outstanding.

## Next playtest

Use a Windows export with the private Steam extension, built from the reviewed branch. Never publish private binaries or credentials. Check the version in Party on every PC. Use separate signed-in accounts on two networks, starting with a host and two guests. In Hawmoor, host through Steam, invite both players and enter Salt Court. Confirm guests see each other moving. Have one guest return to town. The remaining pair should still be able to move, hit enemies and see the correct party count. Return the host to town, reinvite, then quit the host in the dungeon. Both guests should return to town alone. Repeat with five and grouped guest exits. Record the build, role, exact step, time and redacted error lines. Keep lobby IDs, names, addresses and raw logs private.

## Earlier results

Code fb6e92094361115a6844d75b115470f42825a8be batched the roster broadcast. Tested with the floor patch from #134 present.

- Baseline bash tests/coop_test.sh salt reported success with 12 host ENet send errors including net.gd:374. Earlier salt2 logs also had 12.
- bash tests/departures.sh passed. Four guests disconnect in one host pause, then in a separate run wait for each prior departure. Both host rosters returned to one. The script checks raw logs.
- bash tests/coop_test.sh salt and salt2 passed gameplay assertions after the change, but still logged six and one host send errors respectively. The first host log no longer showed the GDScript disconnect callback. Counts depend on timing. Do not treat the green output as a clean exit.
