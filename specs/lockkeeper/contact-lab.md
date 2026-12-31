# LK19 • Contact lab

Gabe requested a combat physics lab, paired first-person footage and a coordinated assignment for the player agent. Reuse the Version B room, original attacks and real camera. No shared combat, campaign, collision layer or project setting changes.

- [Guess] Start with an exposed slam, the same slam sidestepped after lock, a rail sweep and an identical sweep with a solid obstacle. Stage each start and reset between trials. Leave normal movement available. Give the player a way to retry both attacks manually.
- Compare Godot Physics and built-in Jolt in separate projects using the same clock, aim, player, starting floor, input and seed. Inspect health loss, world stops, impact point, player displacement, duplicate hits, recovery and clearance. Distinguish area damage from a tooth strike. Do not retune a failed case.
- [Guess] Test a freestanding solid post using the existing room geometry helpers. A camera ray or a rail alone is insufficient proof of cover. No new player damage or new assets.
- Include a late sidestep. Separate actual tooth overlap at damage time from the authored area around the slam. Sample movement starts at one-tick intervals on the same clock. A successful movement needs positive time before the uninterrupted deadline. Check the returning weapon against the solid post.
- [Guess] Compare a forward escape inside the sweep arc against the same stationary sweep. Use the original gallery rail and real input. Measure independently of the leftward slam sidestep. Treat missing stationary hits, duplicate damage and interrupted casts as failed controls.

## LK19B • Combined review

Gabe requested both agents' work in one test build. Base on FP8 #145, replay the Version B trial changes from #143, guest playback #136 with its #135 dependency and the isolated LK19 lab. Keep each source branch intact. No merges. Verify the actual Knight basic attack against the kneeling boss using the solo contact flag and a second process for the guest warnings. Online attacks retain existing network timing.

[Guess] The near-rail slam and wall-side sweep require the host's local pose parameters on the existing trial windup_key tell. At cast start pass the initial guard and either the slam pitch, yaw and weight or the sweep north angle and clearance. Preserve the existing pose, damage authority and cancellation. Verify matching local grip and bit positions at common animation phases. Keep all shared networking files identical to the corresponding upstream agent version.

Run --autotest=keeper_counter with --first-person --knight-contact and the Barrow Knight. Stage the boss's normal successful reversal handler. Close with forward movement and hold the primary attack for three actual hits during full kneel. Record projected blade span in the next process sample. This is a viewmodel check, not a swept sword collider. [Guess] Aim 3.3 m above his feet, then use --low-aim for a diagnostic at 2.1 m. Report rejected input to the player agent without bypassing targeting.
