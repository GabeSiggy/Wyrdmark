# Glassmere combat trials

[Guess] Compare two support and two ranged rogue interpretations in a disposable local arena launched from Forge. Keep saves and the live roster untouched. No network or telemetry. Each gets two outfit studies and six active skills. Test by protecting a companion through three attacks, then defeating the warden. The same enemy and attack clock make comparisons meaningful.

[Guess] The Veil Reader trades sight for foreknowledge. A blindfold and ivory mantle signal a ranged ward specialist who needs time to prepare. The Grief Binder inherits the pain of others. Bound arms and violet thread signal a healer who must keep attacking. The Mist Corsair trades a hand for passage through fog. A translucent sword arm signals a mobile duelist with a short finishing range. The Wreck Captain carries the drowned crew's anchor. A heavy copper silhouette signals a midrange controller who benefits from keeping targets near the lantern.

Follow-up after selection — port winning mechanics to action combat, test with real party targeting and input bindings, then commission rigged outfits. This is a design experiment.

## Review guide

[Guess] Each loadout has six active slots. Pick a favorite loop before tuning values. All names, character appearances, prices, health, ranges, timing, automatic targeting, companion and encounter rules are provisional. Outfits change portraits and casting color only.

| Study | First sequence | What to watch |
| --- | --- | --- |
| Veil Reader | 3 → 4 → 6, then 2 on red | Does seeing the next card make the choice interesting? |
| Grief Binder | 2 → 1 → 5 → 3 | Sever early for burst or keep healing through damage. |
| Mist Corsair | 5 → 2 → 1 → 3 → 6 | Can a knife opener and retreat keep the ranged identity? |
| Wreck Captain | 2 → 1 → 4 → 5 → 3 → 6 | Is it worth leaving the beacon up for another salvo? |

[Guess] Reserve ideas for future playtests, outside the current buttons.

- Reader — Invert swaps heal and burn. Spare Hand banks a card. Twin Cups splits healing. Eclipse converts an unused shield to damage. False Dawn delays a lethal blow. Last Page repeats the previous suit.
- Binder — Mourning Veil muffles an enemy cast. Red Stitch links two allies. Black Wax stores excess healing. Funeral Choir spreads the bond. Unpick removes a curse. Tithe converts lost life into a barrier.
- Corsair — Return Knife retraces its flight. Salt Step swaps with a decoy. Boarding Line pulls the player to a wall. Dead Reckoning rewards a long shot. Low Fog obscures a retreat. Last Laugh leaves a delayed slash.
- Captain — Ghost Crew repeats a salvo. Keelhaul drags a target through the beacon. Bell Buoy warns of attacks. Black Flag protects nearby allies. Salvage repairs the lantern. High Tide pushes enemies to the edge.

## Rendering review

The shared conversation reports a local pass from 5,723,583 triangles and 494 mesh instances to about 2.83 million and 268. Confirm the combined Playtest revision before treating that as current. At those rounded figures it still needs about 330,000 triangles and 28 instances removed to reach 2.5 million and 240. Mesh count alone cannot establish GPU time. This branch makes no hub budget claim.

1. Capture the same quay, gate and skyline camera paths at fixed resolution. Record scenery totals, visible primitives, draw calls, GPU memory, median and p95 frame times. Compare shadows on/off and half resolution to separate CPU submission, geometry and pixel costs.
2. Preserve the near silhouettes and the horizon. Replace inaccessible roofs, back walls and individual railings beyond the street turn with a merged silhouette per district. Trial the 26 m transition with hysteresis. Use a slow moving distant layer for cliffs with visible parallax and put effectively infinite terrain in the sky. Keep railings and a visible lower district in the foreground to convey depth.
3. Sculpt.tree expands indexed geometry into batches. Instance repeated trees per species and street cell only after measuring. One giant MultiMesh loses individual culling. Instancing alone will not cut visible triangle counts. Bake a second crown with fewer branches and cards and measure overdraw. Forge now grades leaf color vertically without new faces. Compare the two crowns at noon and dusk before porting to the hub.
4. Audit textures independently. Share stone trim and tiled normals, paint dampness with vertex colors and pack compatible grayscale masks. Keep mipmaps. A 4096 square RGBA8 texture with a full mip chain costs about 85 MiB uncompressed versus 21 MiB at 2048. Measure actual imported compression before projecting savings. Use the recovered budget for unique close surfaces at the gate.
5. Re-run E2 and the performance route. Check for skyline pops, gaps in canopy, disappearing shadows and texture shimmer. Reject changes that move cost from geometry to alpha overdraw without improving frame time.

[Godot visibility ranges](https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html) · [MultiMesh](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html) · [Bungie spacewalk composition](https://www.bungie.net/7/en/News/article/50141)

## Checkpoint

Branch chatgpt/glassmere-class-trials on creative-workshop. Tested all four automated fights in Chromium and instantiated ten tree recipes in Godot 4.8. Headless Forge can write layouts but rendered verification awaits a graphics session. Next check Windows F7, load Twin Courts, walk both galleries and compare both outfits. No production roster or live hub edits.
