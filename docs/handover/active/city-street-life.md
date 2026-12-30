# SC2 • Street life • review

Owner request • dress the Sunken City streets with Forge items, varied remains and first-person footage.
Branch chatgpt/city-street-life on #160 at 5a18bae. Target chatgpt/sandbox. Reuses three unmodified original Forge generators from #161 at b07aa52. Other agent retains the player, network and main scene. No route, collision, draft, release or save changes.

## Scope and assumptions

Use a separate inherited Salt Court scene with the existing mega layout. Focus first on two actual streets at z 98 and -56. Dress 13 fronts, keep the doorways readable, and keep the middle open. Dressing is visual only. Assume the stone plane is close to the generated wall bounds. Check trim, corner baskets and boots on hardware. Six short-range warm lights have no shadows. Shared prototypes stop drawing at 32 m. Revalidate anchors if the maze, cell size or buildings change. The new poses are scenery. They have no loot, health, AI or collision.

## Reproduce

Use Godot 4.8 in a disposable profile. From the imported branch run

    godot res://prototypes/street_life/streets.tscn -- --first-person --knight-contact --class=barrow_knight --start=shingle --autotest=street_walk --explore-streets

This starts the Knight facing the market. Walk east through the ferry and vigil. This inspection mode hides HUD and enemies and enables protection. For normal campaign play with these details launch the same scene without the autotest and explore arguments. The original scenes/salt_court.tscn stays untouched.

    godot --headless --fixed-fps 15 res://prototypes/street_life/streets.tscn -- --first-person --knight-contact --class=barrow_knight --start=shingle --autotest=street_walk

Initial live market test left the lane near (-70,-14,97.5) after the pan. Suspect a patrol pull. Disabling enemies only in the inspection harness let all six staged starts walk more than 13 m with actual movement input, including the reverse walk. 84 pieces, 71 unique meshes, zero missing faces. Rerun after gaze adjustment. Each film job uses one start, 75 frames at 15 fps, real first-person camera at FOV 70, HUD hidden and enemies disabled. Review rendering and full CI in the draft. No multiplayer, hardware performance or encounter balance claim.
