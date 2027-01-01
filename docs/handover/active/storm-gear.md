# Equipped Stormcaller weapons and armor

[Draft #188](https://github.com/GabeSiggy/Wyrdmark/pull/188) • 2027-01-01
on chatgpt/storm-gear stacked on #187 at a91f70f6441f72ed20dc1e08e42295dc952094c9.
New clean worktree. [Design and controls](../../../specs/gearing/storm-gear.md).
Code fbeeda8 reuses the relic factory, its shader and armory support from
main 56ab11e. Changes to cosmetics there remain separate from equipped stats.
Use the disposable solo launcher. No persistent migration or multiplayer changes.

Seed 29 with Eye of the Gale and Mistweave cleared the first Wrecker and
Tidecaller in 6.2 seconds at fixed 15 FPS, with 8240 HP left. One critical
hit, two arcs, seven casts. This is a single scripted pull. Compare other
builds by hand before generalizing. The bracket shortcut test cycled all
four staves and three sets, mixed a piece via the bag and toggled the cursor.

Godot 4.8 headless passed 2,480 unit checks, the Street Watch control,
the old tempo replay, gear_keys and storm_gear. Repeated swaps kept 17
spares and a gear score of 105. The trial uses first-person weapon meshes
and stat-only armor changes. No Windows, multiplayer or full suite run.
Next check repeated pulls, performance on a gaming PC and cross-class balance.
