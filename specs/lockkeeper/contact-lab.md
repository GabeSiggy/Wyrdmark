# LK19 • Contact lab

Gabe requested a combat physics lab, paired first-person footage and a coordinated assignment for the player agent. Reuse the Version B room, original attacks and real camera. No shared combat, campaign, collision layer or project setting changes.

- [Guess] Start with an exposed slam, the same slam sidestepped after lock, a rail sweep and an identical sweep with a solid obstacle. Stage each start and reset between trials. Leave normal movement available. Give the player a way to retry both attacks manually.
- Compare Godot Physics and built-in Jolt in separate projects using the same clock, aim, player, starting floor, input and seed. Inspect health loss, world stops, impact point, player displacement, duplicate hits, recovery and clearance. Distinguish area damage from a tooth strike. Do not retune a failed case.
- [Guess] Test a freestanding solid post using the existing room geometry helpers. A camera ray or a rail alone is insufficient proof of cover. No new player damage or new assets.
- Include a late sidestep. Separate actual tooth overlap at damage time from the authored area around the slam. Sample movement starts at one-tick intervals on the same clock. A successful movement needs positive time before the uninterrupted deadline. Check the returning weapon against the solid post.
