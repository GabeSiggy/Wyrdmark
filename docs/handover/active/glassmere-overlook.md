# Glassmere overlook • WS13–15

[PR 105 research](https://github.com/GabeSiggy/Wyrdmark/pull/105) at 21ebc0c864e2bc34459b20d491518aa3c7505bf5 is a documentation proposal. Owner: Codex, environment art. Base: [Twin Courts #103](https://github.com/GabeSiggy/Wyrdmark/pull/103) at 463ec4d646fb5bc5f60da869534fa78992dfad4f, which contains [Forge #96](https://github.com/GabeSiggy/Wyrdmark/pull/96) at 63b9dc29c702f97afc855aa212600586e1d34b46. Implementation: chatgpt/glassmere-overlook at 8669f330727d3172c3b87b34a2d8e3d3bf511e3e. No live hub, global sky, roster, Starter template or Twin Courts changes.

## Review

The research correctly separates the Bungie composition examples from proposed dimensions. At the rail the two trial diameters both span about 23 degrees. For a 10 m strafe the center moves about 2.9 or 1.4 degrees respectively. The water setting conflicts with the owner's dry autumn forest direction. We used a cloud-filled valley instead. The first test put the rail across the roofs. Lowering its crest and taking the camera closer to the edge revealed roofs and trees when looking down.

The old 2.83 million hub count in #105 is outdated. A later local parallax run reported 2,376,561 triangles and 208 ordinary meshes on a different branch. Neither figure predicts Forge cost. Rerun the actual hub tests and camera checks on any integration candidate before porting.

[Watch the 36 second comparison](../../../tools/creative/overlook-media/comparison.mp4) · [How to adjust it](../../../tools/creative/README.md)

![Amber hour, near](../../../tools/creative/overlook-media/amber.jpg)
![Marsh fog, far](../../../tools/creative/overlook-media/fog.jpg)

The four nine-second pairs show gallery versus near and near versus far, first in amber, then fog. Fixed camera paths at 24 fps. The footage is a visual comparison, not a recording of achieved frame rate. The first approach starts beneath the thorn arch. The camera crosses the terrace, strafes 10 m, looks down, then turns and returns. The rapid rail motion and slower roof motion carry most of the depth. The farther ring recedes more in fog. Keep the near version as the initial setting for legibility. Decorative silhouettes, repeated roofs and the hard lower ridge edges need art review before production. M hides the valley mist only. Global weather still applies.

## Portal alignment • current F6 default

[Through the arch](../../../tools/creative/overlook-media/portal.jpg) · [Overlook](../../../tools/creative/overlook-media/portal-rail.jpg)

Press 4 to line up both rings from the center of the walkway. The original 80/200 and 160/400 ratios match, so one rim hides the other. Even a 110 m near ring almost merged at the left edge. This preview uses 130 m at 200 m, with 9° yaw and −33° roll. The far ring is 160 m at 400 m. Both centers follow the same ray from the original eye point, with real parallax during the strafe. Use Down five times to compare 80 m, and Q/E to adjust yaw. This is a visual preview only. No change to travel or collision. Append --portal-only to --verify-overlook to isolate the aligned view.

## Paired follow-up

The side-by-side comparison is available on 3. Press 3 to restore both rings. The near center is 12° left, 200 m out, with −24° yaw and −19° roll. The far center is 13° right, 400 m out and slightly higher. Distances are horizontal from the central rail position. The different breaks are achieved by turning shared geometry. Q and E turn the near ring, and the arrows change only its scale and distance. The first test was too tightly spaced, making the two inner rims appear joined. The second version separates them through the arch. [Amber hour](../../../tools/creative/overlook-media/both.jpg)

The two-ring valley inventory is 30,138 triangles and seven mesh nodes, with no extra lights. The following measurements cover the earlier single-ring modes only. Use --both-only with --verify-overlook to measure or film just the pair.

## Measurements

Godot 4.8 stable Forward+, RTX 4070, 1280 × 720, vertical FOV 62°, 1500 m far clip, project quality defaults, VSync disabled. One isolated 188-piece Glassmere starter. For each configuration, warm up for 45 draws then sample 270 frame-post-draw intervals on the same nine-second path. Median draw calls and primitives are Godot frame counters across passes. Frame intervals include CPU scheduling. Small timing differences are within the noise of a single run.

| Mood | View | Calls | Primitives | Reported video MiB | Median ms | p95 ms |
|---|---|---:|---:|---:|---:|---:|
| Amber | Gallery | 25 | 189712 | 572.1 | 9.996 | 12.130 |
| Amber | 80 / 200 | 34 | 217514 | 572.1 | 9.992 | 12.152 |
| Amber | 160 / 400 | 34 | 217514 | 572.1 | 10.007 | 12.162 |
| Fog | Gallery | 12 | 185266 | 572.1 | 10.010 | 12.026 |
| Fog | 80 / 200 | 21 | 213068 | 572.1 | 10.003 | 12.056 |
| Fog | 160 / 400 | 21 | 213068 | 572.1 | 10.008 | 12.020 |

The baseline retains the gallery and hides the already loaded valley. Reported video memory is a device counter. The incremental allocation is unknown. Node inventory counts mesh instances including MultiMesh nodes and hidden LODs, excludes UI and thumbnail viewports, and counts actual Light3D nodes. It differs from E2. Editor alone: 771,479 triangles / 479 pieces / 1 light. With temporary gallery and valley loaded: 816,455 / 533 / 1. The valley accounts for 27,802 triangles and 6 pieces of the 44,976 / 54 added. The earlier 793,004-triangle valley used full-detail trees. The final one batches lower-detail autumn foliage with the existing bark and leaf materials.

## Repeat and continue

Use an isolated Workshop checkout with tools/creative/workshop-profile.example copied to override.cfg. Import first. Run from the root:

~~~sh
godot --path . --windowed --resolution 1280x720 --disable-vsync res://tools/creative/workshop.tscn -- --autotest=workshop --forge=glassmere --verify-overlook
~~~

Append --film-overlook for the separate 216-frame-per-view JPEG runs, or --quick-overlook for three stills per view. Output goes to the printed user://creative/checks/<run>/glassmere/film directory. For regular editing leave off verification flags. Checks passed for camera restoration, size/distance and mist controls, unchanged saved draft checksum, and reloading 188 items. The separate --verify-forge run passed Glassmere, blank, pass, reload, materials, favorites, hotbar, prefab, path, biome, weather and walk. Unit: 2,436 checks passed.

Next: ask the owner to try F6 in the two moods. Then test a real jump and a reverse approach with the Playtest player in an isolated scene. The gallery has camera bounds only. Verify actual collision, jump arc, landing contrast and side views before any promotion. Keep it separate from saved layouts and the live hub until approved.
