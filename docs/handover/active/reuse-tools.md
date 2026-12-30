# Reuse review • AVAILABLE • Cross-thread assignment

Gabe asked both agents to reuse existing tools when applicable. This is a work assignment for the next relevant PR. Preserve the player's comparison build, save folders, Steam packages, existing input, network authority and campaign. Record the code reused or the reason a candidate missed the requirement in that PR.

## Player and integration owner • after #141 and #142

1. Extend the existing camera practice, storm sightline and party checks. Run both views at the same rail. Log first visible target, first blocking world shape, server damage and hit count. Reject a hit through cover or a second hit on the same target during a single sweep. Compare the eye ray to the weapon path. Use existing target selection and Godot queries before adding a hitbox library.
2. For physics, record the resolved 3D engine on the editor and Windows export. The project has no explicit override. Compare movement across the stair seam, rail collision and camera clearance in the current build. If a backend difference explains a bug, test built-in Jolt in an isolated copy. Keep the existing default for comparison.
3. For FX, try one original bronze warning against the existing water and the player's busiest cast. Measure frame time and visibility with five players. Prefer existing Fx and particle paths. Consider Effekseer only for a measured authoring gap. Check Windows export and a headless host before considering adoption. No shared FX or HUD work is assigned to the encounter branch.
4. In the next outdoor Forge study, keep a fixed landmark visible between trees and compare one existing hill against a Terrain3D tile in a separate project. Record draw calls, frame times, collision, navigation, load time and a save round trip. Leave the current Glassmere and Forge drafts alone.

## Encounter owner

Test the existing WalkMap in the gallery with --keeper-nav, then additionally --keeper-north. Keep both opt-in. Record who attacks during the turn to the wheel and how much warning is visible. Share any need for a player-facing directional cue as a proposal before editing shared systems. [Reproduction](keeper-lanes.md).

## What the recordings identify

| Upstream | Practical choice |
| --- | --- |
| [Jolt Physics](https://github.com/jrouwe/JoltPhysics) • MIT | [Godot integration](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html) ships in Godot 4.8. No separate extension needed. A different solver cannot plan a route around stairs. |
| [Recast Navigation](https://github.com/recastnavigation/recastnavigation) • zlib | Use scripts/core/walk_map.gd and scripts/enemies/walk_path.gd. Godot handles the mesh bake and path query. The [bake radius](https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_using_navigationmeshes.html) matters at corners. The map uses 0.50 m and the Brute uses 0.84 m. Do not infer clearance from a valid path or assume DetourCrowd is running. |
| [Terrain3D](https://github.com/TokisanGames/Terrain3D/releases/tag/v1.1.0-stable) • MIT | Release 1.1.0 explicitly lists Godot 4.8. Candidate for large outdoor heightfields. Retain authored walls, decks and interiors. |
| [EffekseerForGodot4](https://github.com/effekseer/EffekseerForGodot4/releases) • MIT | The release notes discuss 4.6 and 4.7. Test exact 4.8 binaries and exporters first. Keep collision and damage independent of particles. |
| [Voxel Tools](https://github.com/Zylann/godot_voxel) • MIT | Defer until digging or editable volume terrain is a real requirement. A new terrain format would introduce save and replication work. |
| [GoHitHurt](https://github.com/wokidoo/GoHitHurt) • MIT | Reference for separating hit volumes from receivers. Retain the world collision pass, attack ownership and deduplication. |
| [LimboAI](https://github.com/limbonaut/limboai) • MIT | Reference for state inspection. Keep authored boss scripts. First measure overlapping commitments using current event logs. |

Only five repositories were named in the first recording. The other five tiles identified categories. The second recording supplied examples without a verifiable package URL, revision or license. Use the design prompts independently. The eye-level hedge and dome approach suggest sightline tests. A spreading wake and shallows suggest checking water direction and depth. River routes, canopy gaps and linked farms suggest guiding players between landmarks. Seasonal swaps, paper tree pop-in and shafts fading into mist are optional art studies. Avoid importing the advertised bundle.

Before shipping any external component, pin its source and version, retain license notices, inspect bundled dependencies and test removal in a disposable project. Licenses above concern source code. Only original or documented CC0 art and audio may enter this project. No plugins, packs or third-party assets were installed for this review.

## Measured on LK18

[Posted to the player thread](https://github.com/GabeSiggy/Wyrdmark/pull/142#issuecomment-8206577249). No acknowledgment assumed. In Godot 4.8.stable.official.6b1d9928d, Engine.get_copyright_info() lists both Jolt Physics and Recast. The local headless project reports DEFAULT and root.world_3d.direct_space_state.get_class() reports GodotPhysicsDirectSpaceState3D. A separate disposable copy with physics/3d/physics_engine set to Jolt Physics returned JoltPhysicsDirectSpaceState3D. No tracked project settings changed.

With both LK18 flags, the same FP3 solo route reached 1.976 m and 1.981 m respectively. Both recorded first health loss at tick 401 and 453.75 total damage by reversal. Static legs took 231, 256, 563 and 223 ticks with each backend. West focus and bypass both passed on both. Keep the current settings. We have evidence for navigation reuse and no demonstrated benefit from changing the solver on this route. Exported builds and other levels may differ.
