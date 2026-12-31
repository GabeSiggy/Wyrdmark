# SC2 • Street life • review

Owner request • dress the Sunken City streets with Forge items, varied remains and first-person footage.
Branch chatgpt/city-street-life on #160 at 5a18bae. Target chatgpt/sandbox. Reuses three unmodified original Forge generators from #161 at b07aa52. Other agent retains the player, network and main scene. No route, collision, draft, release or save changes.

## Scope and assumptions

Use a separate inherited Salt Court scene with the existing mega layout. Focus first on two actual streets at z 98 and -56. Dress 13 fronts, keep the doorways readable, and keep the middle open. Dressing is visual only. Assume the stone plane is close to the generated wall bounds. Check trim, corner baskets and boots on hardware. Six short-range warm lights have no shadows. Shared prototypes stop drawing at 32 m. Revalidate anchors if the maze, cell size or buildings change. The new poses are scenery. They have no loot, health, AI or collision.

## Reproduce

On Windows run `Walk Sunken Streets.cmd` and choose 1 for the market or 2 for the bookbinder. Use Godot 4.8 in a disposable profile. From the imported branch run

    godot res://prototypes/street_life/streets.tscn -- --first-person --knight-contact --class=barrow_knight --start=shingle --autotest=street_walk --explore-streets

This starts the Knight facing the market. Walk east through the ferry and vigil. This inspection mode hides HUD and enemies and enables protection. For normal campaign play with these details launch the same scene without the autotest and explore arguments. The original scenes/salt_court.tscn stays untouched.

    godot --headless --fixed-fps 15 res://prototypes/street_life/streets.tscn -- --first-person --knight-contact --class=barrow_knight --start=shingle --autotest=street_walk

Initial live market test left the lane near (-70,-14,97.5) after the pan. Reproduced with level seed 4050960821 in a temporary diagnostic. A pull towards (-80.67,-14,96.88) began at sample 68 and forced the Knight off line at 71. Disabling enemies only in the inspection harness let all six staged starts walk more than 13 m with actual movement input, including the reverse walk. 84 pieces, 71 unique meshes, zero missing faces. Retested after gaze adjustment. Each film job uses one start, 75 frames at 15 fps, real first-person camera at FOV 70, HUD hidden and enemies disabled. Review rendering and full CI in the draft. No multiplayer, hardware performance or encounter balance claim.


## Follow-up checks

At the six staged starts on the filming branch the Knight walked about 13.43 m per shot. The clearance test checks that all 84 new visual bounds are mutually disjoint and stay at least 1.5 m from the centreline. The measured full strip is 3.04 m. Ground layer rays found floor within 4 cm of the base at the centre of each of the 52 low props. This excludes pre-existing buildings, set dressing and enemies. It does not establish combat safety. The unmodified movement controller and world collision determine traversal.

Re-ran all six headlessly with the added checks, seed 2557764580. The Godot command behind option 2 also entered exploration at (-106,-13.93,-56) under Linux with --quit-after 45. Windows batch execution and real Steam behaviour remain untested.

[Six original capture jobs](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52772260034) succeeded at 23c7ba16904bd2204da312111af2ce43afc25ba4. Inspected all six, 75 frames each. Contact sheet highlights include market, shelter, seated ferryman, bookbinder, kneeling mourner and reverse alley. Props and lighting are unchanged in the launcher follow-up. Upper masonry still repeats. Review each shop's overhead trim and distance readability before expanding coverage. [Parent checks](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52768431344) failed salt-nine, salt-nine-five, coop-oran and coop-dahan before street work. Do not promote to a party build.
