# Senan • Lockkeeper trial

Owner selected A, the drowned lockkeeper. Retain the long hair, visible eyes, bare strong arm, single bronze shoulder, work apron, chains and key. No bell helmet or reef carapace. Test the raised platform attack without touching Glassmere or converting the live Salt Court layout.

- LK1 [Guess] Opt in through Salt Court trial only. Add a temporary east gallery 2.6 m up with a 1.1 m rail, reached by stairs. Keep original wheel and plate locations.
- LK2 [Guess] Aim once. Take the key up with both hands and land beyond the rail at the original 2.2 s cast deadline. On the floor retain the normal sweep. Reuse damage, reach and knockback. A gallery impact is localized around the teeth, not the entire cone below.
- LK3 [Guess] Use the actual collision world for clearance, stop on intervening solids, never damage through them. No player tracking after commitment. Check interruption, dodging and ground-level safety.
- LK4 Isolate saves. Preserve original art and test standard Senan separately. No multiplayer claim for the prototype.

## Playing the prototype
Launch Lockkeeper.cmd, choose a class, then wait on the gallery for his first swing. Move along the rail after his foot plants. Use the south stairs to test the floor sweep. Option 6 runs the slam, dodge and sideways sweep. Option 7 reverses the leading edge for comparison. The regular game keeps the original model and room. Standard Forge drafts do not load in this scene.

Godot 4.8 command for free play, with character saving disabled:

    godot --path . res://scenes/salt_court_trial.tscn -- --room=senan --lockkeeper --autotest=lockkeeper --class=wreck_captain --practice

[Guess] Stand-off is 10 m. Contact radius 1.85 m with 1.25 m tolerance in height. Gallery has no plate or wheel. Its occupants are excluded from the water pull but still face bad air. Discrete sweep samples guard against fast rotation. The weapon uses a conservative ring envelope, shaft and three tooth boxes. Arm probes test for world obstacles during a strike. This is an animated trial with limited arm stretch, not a ragdoll. Movement uses the original capsule. Passive poses and recovery can still overlap scenery. The ground attack retains the cone, with sight and height checks. Look for issues near the end of the railing, at the staircase, and with overhead camera framing.

Run bash tests/check.sh lockkeeper lockkeeper-live salt-senan salt-senan-three salt-art. Inspect both cinematic and player camera views before promoting to the main dungeon.

## LK5 • Both gallery attacks (confirmed)
The owner wants a left-to-right sweep and the overhead slam. "Up and over" means clear the railing without sweeping through the floor. [Guess] Alternate starting with the slam. The sweep draws to Senan's left during the same 2.2 second warning, then travels across him for 0.72 s. Test against the player's actual collision capsule at the moving teeth. A crosswise sidestep is dangerous. Move away from the edge to clear the arc. Recoil lifts the key out of reach without a second hit. Never hit through an obstacle.

## LK6 • Sideways slice
Gabriel wants Senan to turn the key sideways when slicing. Keep the vertical strike unchanged. [Guess] Roll a quarter turn during the gallery wind-up, teeth leading by default. The --reverse-edge flag trials teeth trailing. Track rail clearance at the lowest metal collar, check both orientations in motion, return to a normal grip after follow-through. The pending direction choice is reversible.

## LK7 • The drowned masonry
Gabriel chose cursed ruins with faintly luminous veins and seaweed. Break up the large walls with branching cracks. Review the full room from the entrance, gallery, wheels and floor with either side flooded. Preserve Senan's silhouette, attack warnings, switches, rail, access and timing.
[Guess] Try muted sea glass in the fissures, long kelp below the outfalls, shell colonies and salt at the former flood line. Leave the centre of the pipe wall quiet behind the boss. Trial only until reviewed.

[Guess] Use a blind drain behind the isolated trial entrance to hide the exposed sky. No collision or new route. Widen the veins after the first gallery review.

## LK8 • Water in motion
Gabriel wants visible pours from the two great pipes, mist where they land, less repetitive pillars and in-engine footage.
[Guess] The flooded side runs hard while the drained side leaks. Follow the animated water surface, with a shorter throw behind the east gallery. Keep spray and foam local to the mouths. Distinguish repaired pillars, load-bearing piers and overgrown shafts with bronze, masonry and kelp. No change to mechanics, sound or collision. Trial only.

## LK9 • Recover without repeating the warning
Given a completed gallery strike, when Senan recovers, then lift the teeth clear and draw the grip back to guard without a second wind-up or another hit. Keep the sideways slice, upright slam, contact paths, warning timings and interruption handling. [Guess] Let the shoulders settle ahead of the heavy key. Exercise both edge directions and sample the grip, hands, body and teeth through recovery. Compare the gallery camera and player view. Animation only. The original Salt Court stays separate.
