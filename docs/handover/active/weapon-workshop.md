# Weapon workshop checkpoint

The director asked for consistent future production. [Start here](../../../tools/blender/WEAPONS.md). Branch chatgpt/weapon-workshop, implementation 61e8fc94d7699907ecbe101d09c9e2a69e74f619. [Draft lookup](https://github.com/GabeSiggy/Wyrdmark/pulls?q=head%3Achatgpt%2Fweapon-workshop). Stacked on #201 c0a0923, itself on #200. Preserve parent order. No merge authorization.

AGENTS.md points to the benchmark and clay review. Saved recipes, environment versions and a read-only asset check. Reused the Reaper reduction script from 2a78c79. No change to game assets, combat or other agents' work. Unrelated editor sidecars excluded.

Validated the full Hollow King build in fresh folders. See the guide for triangle variation and Blender warning. Current Hollow King, Sunshard and Ember Sentence passed. The checkout's 84,210-triangle Marrow Reaper correctly fails the new standalone check. Re-running reduction from the saved bake produced the exact earlier 72,000-triangle GLB (Git blob 500ed18494f5efc1beae6671f8adb2ee0ace946d) and passed in staging. Resolve the earlier Reaper branch before release. No new Godot, multiplayer or clean dependency install test on this tools-only branch. Check CI on the draft.

Local sibling folder Wyrdmark Weapon Masters c0a0923 contains five editable studies, four high-detail scenes and source sets, game snapshot, scripts ZIP and checksums. Back up the whole folder separately for exact source transfer. The scripts regenerate comparable masters, not guaranteed byte-identical data. Future work needs the director's decision on #201 clay before detailing Gravekeeper's Due.
