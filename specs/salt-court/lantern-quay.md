# Lantern Quay • district review

[Guess] Follow the Shingle arrival to Senan along the existing route. This was the night shift at the salt works. The workers pulled the last rescue boat up into the roof and left the catch to rot. The opening below each brass collar points down the main road. A discarded anchor marks the end of the dry dock.

Keep the six arrivals and every junction. Leave at least 1.5 m either side of the route centre. Check the real player and enemy routes. Only this district gets new geometry. Match five eye positions before and after and keep a sixty-second camera walk and plan. No combat changes. Sources are original procedural geometry in scripts/scenery/lantern_quay.gd and the existing Wyrdmark Props, CourtProps and Sculpt libraries. No external assets.

## Reproduction

Run Godot 4.8 on res://scenes/salt_court.tscn with -- --start=shingle --first-person --class=stormcaller. Append --quay-baseline for the older route. Add --autotest=quay --out=PATH for the five matched eyes. Use --film with --fixed-fps 10 before the scene name for the 600-frame route. --preview disables shadows and MSAA and shortens the far plane for software capture. The camera follows the route with enemies held still. Movement is tested separately.

Run prototypes/lantern_quay/Benchmark.cmd on the target machine. Keep the window foregrounded. Compare the GPU and actual window dimensions in the two logs. This requests 1920 by 1080 with VSync off and uses 100 warm-up frames then 300 measured frames per station. The engine supplies total draw calls and rendered primitives per frame. Primitives approximate triangle counts for triangle meshes and can include other primitives. Check the busiest area again in live play with the graphics profiler. No RTX result yet.
