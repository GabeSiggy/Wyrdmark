# Lantern Quay • The unfinished shift

[Guess] Drowned residents compulsively repeat their last jobs. Use the existing market, counting house, overflow, cistern and salt tables. The lost boat is still under guard. Approaching the shore scatters the birds and crabs. Fish hide along the overflow. No residents or wildlife become combat targets or drop loot. Give the existing cistern pack a short watch between winches. Preserve membership, gates, damage, health and the quiet beach. Follow LF1–8, LF12–13 and LF21–23 in the living forest notes.

Compare five identical cameras using --quiet-quay. Check the old route, all spawns and pursuit. Verify the watch moves in idle and stops on engagement. Observe arm motion, returning animals and sounds at the actual sites. Ambient playback is local. The existing Pack manages the patrol. Review solo before testing a group.

Sources are Wyrdmark's existing hub bodies and work animations, Sculpt and Props. All added meshes, sound synthesis, shader and scripts are original.

## Run the scene

Use Godot 4.8 with the following command from the project folder.

    godot --path . res://scenes/salt_court.tscn -- --first-person --class=stormcaller --start=shingle

The night shift is on by default on this draft. Append --quiet-quay to return to the A1 scenery alone. --quay-baseline also removes the A1 props. Start a fresh scene after switching.

For proof, append --autotest=quay_life and one of these options.

- --views --out=PATH takes the five matching pictures. Repeat with --quiet-quay. Hostiles are hidden in both sets.
- --walk-life with --fixed-fps 10 --write-movie walk.avi before the scene records five twelve-second walks with cuts between them. The review camera follows the route at eye height. The player and hostiles are hidden.
- --fight with --fixed-fps 15 --write-movie fight.avi before the scene places a real Stormcaller on the bridge and uses the default loadout, aiming, movement and cooldowns for a short combat excerpt. No god mode, buffs from the driver or changes to encounter stats.
- --preview reduces the capture resolution and disables shadows for software GL. Leave this off for native review.

Run bash tests/check.sh quay-life quay-chase salt-city salt-start-shingle salt-start-cave salt-start-reef salt-start-headland salt-start-ship salt-start-camp salt-walk-1 salt-walk-2 salt-walk-3. Use the A1 benchmark launcher to measure this branch at the original five route stations. The observations in the life review are closer to the workers. The two sets of camera coordinates differ.

The work clips, local alarm and sounds run on each client. They carry no game state, change no save format and need no new messages. Only the existing pack patrol moves actual enemies. Its position can change pull timing. The bell and fabric sounds, drops and footsteps come from Wyrdmark's existing Street Watch Foley bank. The gull cry is original synthesis.
