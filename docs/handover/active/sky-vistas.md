# Large skies and deep views in Wyrdmark

**Research handoff · 28 December 2026 · implementation open**  
Reviewed main at 5c8e951. This note adds no rendering code. Everything under the proposed experiment is [Guess] until reviewed. No change to approved art direction.

## Start here, next agent

Take the **Glassmere overlook** experiment below. First check the current heads of [Forge #96](https://github.com/GabeSiggy/Wyrdmark/pull/96) and [Twin Courts #103](https://github.com/GabeSiggy/Wyrdmark/pull/103). The latter includes the former at the time of writing. The research branch is based on main and does not contain the Forge experiment. Check for newer local work and coordinate the base before editing. Follow AGENTS.md and update the relevant spec before coding. Keep the prototype on its own branch. Record its base SHA, owner, PR, tests and next action in this handoff or link a follow-up from it.

**First deliverable** — one switchable view, a short moving comparison and measured cost. A still image cannot tell us if the distance feels right during a jump.

## What the references establish

- [Bungie on Deep Stone Crypt](https://www.bungie.net/7/en/News/article/50141) describes choosing the underside of the station so jumps direct the eye down toward **Europa**. Eric Cassels tried different distances and sun angles. The route and lighting sell the scale together.
- [Eric Cassels’ portfolio](https://capnok.artstation.com/) lists *Destiny 2: Root of Nightmares skybox* and *Destiny: 2 Europa Orbit*. Use the former to study how a huge shape stays legible across successive landings. That visual reading is our interpretation. These sources do not establish Bungie’s camera ratios, shader code or geometry budgets.
- Apply the composition principles with original Hollow Courts scenery. Do not import Destiny artwork or reproduce a raid layout.

## What already exists

- [Scenery.stage, apply_sky and apply_air](../../../scripts/scenery/scenery.gd) create the sky, set incremental processing with a 128 radiance size, and set the sky contribution to ambient light at 0.5. The [sky shader](../../../assets/scenery/sky.gdshader) already draws clouds, stars, sun glow and a gradient. [Mood data](../../../data/scenery/) controls the palette.
- [Environment spec](../../../specs/environment-art/spec.md) E1, E3, E5 and E17 protect the existing skies, data-driven moods and smooth changes. Preserve the current lighting. A second WorldEnvironment could conflict with the first.
- Godot uses the sky to calculate indirect light and reflections. Adding TIME or changing camera-dependent shader inputs can force costly updates. See [sky shader passes and update conditions](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/sky_shader.html). Keep moving elements out of the global sky for the first test.

## [Guess] Glassmere overlook

Stand under a low arch. Move through it onto a short gallery. The nearest stone rail crosses the view quickly. Below it, half-submerged roofs break through pale mist. Across the water a broken ring of standing stones rises above the cloud line. Let its lower edge disappear behind a ridge. A familiar door on a roof gives the eye a ruler. The return path should show the same ring from a new angle.

| Layer | Build | Why |
| --- | --- | --- |
| Walkable edge | Use the existing arch, floor and column kit. Keep the landing brighter than distant scenery. | Familiar scale and clear footing. |
| Below the player | Place a few roof masses on a shelf outside the playable area. Check the downward sightline before adding detail. | The player sees depth while choosing where to step. |
| Distant landmark | Start with one fixed, low-detail mesh, no collision, navigation, ticking scripts, extra lamps or shadows. Tint it toward the current fog. | It should shift more slowly than the rail as the player moves sideways. This relative movement is parallax. |
| Horizon | Keep the existing sky. If the horizon still feels empty, test a single original ridge silhouette separately. | Isolates which layer earns its cost. |

**Scale test.** Start with an 80 m landmark 200 m away, then compare a 160 m version 400 m away. Both span about 23 degrees when centered. A 10 m sideways walk shifts the nearer center about 2.9 degrees and the farther one about 1.4 degrees. Choose by motion and visibility through fog. These are trial values. Check actual clip distances and terrain first. Avoid enlarging the world or increasing the far clip just to fit the art.

**Forge integration.** Inspect tools/creative/workshop.gd, starter.gd and forge.gd on the Forge branch. Attach a temporary preview under a separate Node3D, off by default. Leave current.cfg, Starter, Twin Courts and saved layouts untouched. If solid ground hides the roofs, use a raised temporary gallery at the edge or an isolated test scene. A sky shader cannot show through opaque terrain. F5 is a walking camera. Confirm jumps and landing readability separately in Playtest before promotion.

## [Guess] Review and performance

1. Capture baseline and enabled runs on the same commit, hardware, resolution, FOV, weather and quality preset. Warm up first. Film approach, reveal, a 10 m strafe, look down and a reverse turn. Compare both bright and foggy moods.
2. Check for sliding landmarks, exposed mesh backs, seams, clipping, flicker, obscured landing edges and unexpected changes in ambient light. Toggle off and reload a saved layout. Verify the draft is unchanged.
3. Record whole-level triangles, pieces and lamps separately from visible primitives, draw calls, GPU memory and median and p95 frame time. Report unavailable counters honestly. Headless tests cannot prove the visual result.
4. Before any hub port, rerun E2 against [the actual rules](../../../tests/scenery_shots.json). At the reviewed revision runewick allows 2,500,000 scenery triangles, 240 pieces and 14 lamps. Compare hub_arrival, hub_harbour and hub_aerial. The other account reported roughly 2.83M and 268 locally. Recheck the combined build. If already over, replace distant detail before adding any. Hiding geometry can improve frame time without reducing whole-level totals.
5. For the hub, test a merged low-detail district behind the quay using [Godot visibility ranges](https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html). Preserve near silhouettes and avoid a visible switch. Defer a second camera or separate viewport until a fixed mesh demonstrably fails. Extra rendering and depth alignment need their own measurements.

## Return to the owner

Attach an A/B clip and the measurements. State whether the reveal reads during movement, which layers to keep, and how to disable them. Leave the shared sky and live hub untouched until review.

| Revision / hardware | View | Triangles / pieces / lamps | Draw calls | GPU memory | Median / p95 ms | Clip |
| --- | --- | --- | --- | --- | --- | --- |
| Pending | Baseline | — | — | — | — | — |
| Pending | Overlook | — | — | — | — | — |
