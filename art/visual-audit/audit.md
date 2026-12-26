# Wyrdmark | Visual review of main · 17fd358

Godot 4.8 stable, Forward+, RTX 4070, 1600 × 900. I pulled main in a separate clone and ran a disposable source archive with isolated saves. The first reference is [the player’s arrival](hub_arrival.png). Click any image link for full resolution. Files under views are staged camera studies. Automated play includes test readouts and scripted actions. These are visual observations, not performance measurements.

**Decision guide** — Keep protects the design. Polish refines it. Rework keeps its function and changes its presentation. Replace retires the current asset. All proposed art is made in house or uses the documented CC0 library. Follow HC8–10 and leave routes, collision and class outlines intact.

## Inventory

### Hawmoor and stations · Rework
[Arrival](hub_arrival.png) · [market](hub_market.png) · [workshop](hub_workshop.png) · [harbour](hub_harbour.png). In scenes/runewick.tscn, scripts/scenery/runewick_scenery.gd and scripts/hub/, the warm lamps and cobbled route lead naturally into town. Paired straight roof ridges dominate the entrance. The striped sail still sets the harbour’s identity. Replace those silhouettes per HC-T4. Keep the harbour opening, low afternoon light and station footprints. Polish the market by letting the awning and stall contents tell us what is sold before the label appears.

### People, enemies and bosses · Being replaced
[Class preview](characters_full.png) · [town](hub_market.png). Mark the three assets/models/heroes/*.glb, existing enemy bodies including assets/models/ebbwalker_raider.glb, scripts/models/trash_model.gd and scripts/hub/trader_figure.gd **being replaced**. No second body redesign. Treat the current boss bodies in assets/models/{brannoc,morrigh,hrafnkel}.glb as part of the enemy handoff. Keep attack recognition as an acceptance check. No pending branch evaluated.
### Character screens · Replace stage, polish controls
[Create](characters_create.png) · [select](characters_select.png) · [delete](characters_delete.png). scripts/ui/character_stage.gd builds a gray floor and two cylinders with luminous strips. This is the strongest visible prototype cue before play. Keep rotation and the space on either side of the figure. In scripts/ui/character_select.gd and character_creation.gd keep the single left column, enlarge the selected appearance value and separate irreversible actions.
### Training · Rework props
[Approach](yard_start.png) · [casting](yard_casting.png) · [detail](views/yard_sparring.jpg). scenes/training_yard.tscn, scripts/scenery/yard_scenery.gd and scripts/models/dummy_model.gd. Keep the pale day, open circle, posts and clear target spacing. Replace the repeated round targets with bound straw torsos and one tall woven silhouette at the back per HC9. Keep impact centers where they are.
### Sky, atmosphere and lighting · Polish
[Player view](hub_arrival.png) · [higher framing](views/hub_arrival.jpg) · [reflection](views/hub_harbour.jpg). assets/scenery/sky.gdshader combines two scales of still noise, a sun and stars. aurora.gdshader already animates streaks separately. scripts/scenery/scenery_mood.gd and scenery_air.gd are the places to check colour and air together. Keep the violet to peach transition, green curtain, bright harbour and cold yard. In the higher shot a white strip crosses the upper sky. Check with overlays off before attributing it to a shader. Do not flatten the whole scene to fix one highlight.

### Saltgrave · Rework shore, keep progression
[Beach](dungeon_start.png) · [shore detail](views/barrow_cove_ships.jpg) · [stair](views/barrow_stair.jpg) · [hall](views/barrow_hall.jpg) · [circle](views/barrow_circle.jpg) · [causeway](views/barrow_causeway.jpg) · [tomb](views/barrow_tomb.jpg). scripts/scenery/saltgrave_scenery.gd, saltgrave_starts_scenery.gd and scripts/dungeon/barrow_pieces.gd. Bones, hulls and a pale arch lead the eye on entry. HC9’s fallen bell needs to win that first glance. Preserve the wet margin and the transition from peach through green to blue, the pools of firelight and concentric boss floors. Polish the evenly spaced vaults with missing edge stones and mineral stains above reach.
### Wispmire and Bog Yard · Polish
[Lantern path](views/hollow_mirefoot.jpg) · [landing](views/hollow_ship.jpg) · [mound](views/hollow_mound.jpg) · [hall](views/hollow_halls.jpg) · [throne](views/hollow_throne.jpg) · [test room](views/bog_platform.jpg). scripts/scenery/wispmire_scenery.gd, scripts/levels/bog_yard.gd. Keep the low olive mist, pools of light, pale trees and spiral throne. Replace the wreck with a ferry landing per HC-T5. A sagging mooring line and wet piles could frame the mound. The repeated tunnel arches could use alternating roots and damp joints. Keep the test platform plain. These are staged shots, not a playable Hollow clear.
### Props · Keep scans, rework placement
[Stalls](views/hub_market.jpg) · [arena](views/barrow_brannoc.jpg). scripts/scenery/props.gd, sculpt.gd and assets/scans/models/ contain 20 GLBs across rock formations, plants, driftwood, roots, log, stump, containers, chests, statue, fire pit, candlestick, axe and sword. The cove’s paired small structures sit apart on bare sand. A damp footprint and scraps caught on the downwind side would tie them down. Keep the open center. The two chests have separate paths. Neither is a proven duplicate.
### Weapons, armour and cosmetics · Polish
[Knight](characters_create.png) · [Seer](characters_select.png) · [Stormcaller](characters_full.png). tools/blender/heroes.py, kit.py, scripts/models/class_model.gd, scripts/cosmetics/, data/cosmetics/catalog.tres and creation.tres. The catalogue has five entries each for head, outfit and weapon and 25 entries with an empty slot. The sword and staves project clearly above shoulders. The Knight’s blade and shoulders share a cool bright finish. Give cloth, leather and metal different highlight widths before adding decoration. Keep cosmetic changes separate from equipment stats. No claim that every combination fits the incoming bodies.
### Animation · Keep clip structure, polish contact
[Cast](yard_casting.png) · [boss](brannoc_fight.png). scripts/models/class_model.gd, rigged_boss_model.gd, rigged_trash_model.gd and tools/blender/. GLB headers list 13 Knight, 13 Seer, 14 Stormcaller, 6 raider and 10/8/10 Brannoc, Morrigh and final boss clips. Preserve directional motion, windup and release divisions. The run emitted a Godot warning for unnamed blend points in class_model.gd:198. It does not establish a visible glitch. Recheck grip, foot planting and release frames in motion after the rig handoff.

### Cairnmoor · Replace visible blockout
[Road](moor_arrival.png) · [shelter](moor_shieling_raid.png) · [storm](moor_storm_aurochs.png) · [stone](moor_waystones.png). scripts/levels/cairnmoor.gd:31,67–80 uses Greybox for sky, heath and coast. The hard rectangular patches and slab roof read as testing geometry. Keep the low horizon, exposed feel, storm visibility rules and clear event ring. Dress the existing shapes.
### Textures, materials, plants and water · Keep library, polish transitions
[Ground](views/yard_pool.jpg) · [water](stair_after.png) · [wardrobe](cosmetics_wardrobe.png). assets/scans/ has 23 surface folders besides leaves and models. data/scenery/stuff/ controls scale and tint. assets/textures/surfaces/ has 13 generated pairs from tools/make_surfaces.py including mail, steel, hide and skin. scripts/models/surfaces.gd uses alpha for roughness. Keep the 512 px pairs. Keep the nearly uniform gold maps at 1024 or test smaller versions. Look for wetness at contact lines first.

assets/scenery/ contains grain.png, 14 shaders and two includes. Keep land, wall, solid and model as a shared base. Polish leaf and sway with less uniform edge spacing. Keep the visible floor through water (water.gdshader caps opacity at 0.62 by default). Keep fire, glow, halo, motes and portal as accents. The different portal colours are readable across [the square](hub_portals.png). Sky and aurora are covered above.
### Spells, hits and warnings · Rework finish, keep timing
[Chain](bog_lightning_stone_vs_peat.png) · [burst](yard_spender.png) · [overlap](brannoc_fight.png) · [three palettes](settings_tab_4_accessibility.png). scripts/core/fx.gd draws bolts, bursts, cones, discs, particles and damage text. scripts/feel/feel.gd adds hit stop and shake. scripts/core/telegraph.gd separates danger, spread, mark and hazard. The lavender line reads clearly but is evenly thick over long stretches. The spender’s white center consumes the upper body. Keep the solid warning outline, symbols and palette choices ahead of spectacle. Still frames cannot establish how a hit feels.
### Ability icons · Polish
[Bar](yard_chain.png) · [grid](loadout_screen.png). All 95 IDs under data/abilities/ matched entries in data/ui/ability_art.tres. scripts/ui/ability_art.gd defines a 100-unit grid. ability_icon.gd and ability_tile.gd draw school colours, category frames and symbols. Keep all three channels. At bar size borders, small keys and strokes compete. Compare at 75% before adding interior details. icon.svg is the separate 128 px launcher mark. Keep its high contrast and test a smaller export.
### Fonts and windows · Rework hierarchy
[Settings](settings_tab_2_controls.png) · [shop](hub_vendor_window.png) · [bench](carving_preview.png) · [book](recipe_book.png) · [weekly](hub_weekly_window.png) · [wardrobe](cosmetics_wardrobe.png). No tracked TTF, OTF or WOFF files found. scripts/ui/hud.gd sets some labels to 11 and help to 15. Retain a straightforward body face. Reserve original drawn lettering for major headings. scripts/ui/game_window.gd, settings_menu.gd, carving_panel.gd, recipe_book_panel.gd, wardrobe_panel.gd, weekly_panel.gd and scripts/hub/hub_window.gd span several window sizes. Bench choices cluster at the top with a long gap to actions. The settings tabs and large tooltip are useful precedents.
### HUD and results · Rework
[75%](settings_ui_scale_75.png) · [130%](settings_ui_scale_130.png) · [results](cleared.png). scripts/ui/hud.gd, nameplate.gd, event_tracker.gd and scripts/levels/runewick.gd. The meter, help and messages compete with station labels. H already toggles help. The results text shares bottom center with the action bar in this capture. Give results a clear ending region. Keep player and target anchors stable and preserve party space. No five-player run verified.

## Fifteen changes ranked by player impact

Costs estimate the recommended option. Small means a local adjustment, medium means a connected art or UI pass, large means several assets or systems with a playtest. Risks cover gameplay and rendering separately. Each option stands alone.

### 1 · Give the player a clear view of the world
[Hub](hub_arrival.png) · [class stones](characters_class_stones.png) · scripts/ui/hud.gd, scripts/levels/runewick.gd:74–181, scripts/core/greybox.gd:72. **Medium.** Several distant headings occupy the same strip of sky and the help panel covers the left approach. Gameplay risk medium if directions disappear. Frame risk low.
- **A · Recommended.** Show just the nearest station name, plus the one under the reticle. Fold help to a single key hint after onboarding. Keep immediate danger, objectives and target health visible.
- B · Make the square a signed crossroads. A carved anvil, scales and arch on physical posts lead to services. Full labels appear on approach.
- C · Offer a quiet exploration preset with a thin compass and one pinned destination. Keep full labels as an accessibility choice.

### 2 · Let the sky convey distance and weather
[Harbour](hub_harbour.png) · [mountains](views/hub_square.jpg) · [coast](views/barrow_cove.jpg) · assets/scenery/sky.gdshader, aurora.gdshader, scripts/scenery/scenery.gd. **Medium.** The peaks already have scale. Small scattered clouds sit at similar visual depth and the cloud field is fixed. Gameplay risk low if the horizon stays readable. Frame risk medium from extra transparent pixels.
- **A · Recommended.** Keep the existing sky lighting. Paint a high, distant bank of cloud with a sunlit edge, then let thin, ragged low cloud drift slowly in front of it on separate geometry. Leave a gap over the harbour. In Saltgrave let the same bank cast a dark underside over the open sea. Keep a still version on low settings.
- B · Paint a panoramic sky for each existing mood. Give Hawmoor a distant rain shaft, the yard pale wind-stretched clouds and Saltgrave a break of light behind the cliffs. Strong composition at very low moving cost, with less change over time.
- C · Try a rare otherworldly sky. For a few seconds a gap in the existing aurora reveals the enormous shadow of thorn branches far above the ridge. Higher art risk. Test against a natural sky before adopting.

Borrow Destiny 2’s sense of immense distance and one dominant shape. For this world the impressive thing could be the size of a passing storm. Keep the sky’s colours, sunset direction and skyline. Avoid science-fiction objects. Compare a 30-second stationary view, a running approach and a turn toward the sun. Check for sliding horizons, a visible join, blown-out whites and loss of warning contrast. Measure frame time with Extra scenery on and off. Avoid forcing a new lighting calculation every frame.

### 3 · Make the first character screen feel like Hawmoor
[Select](characters_select.png) · scripts/ui/character_stage.gd, character_creation.gd. **Medium.** Gray cylinders and a floating-looking stage introduce a different world. Low gameplay and frame risk with a baked backdrop. Keep hair and weapon edges clear at every rotation.
- **A · Recommended.** A damp stone threshold beneath a hawthorn. Warm lantern light on one cheek, cold sky on the shoulders, town lights out of focus behind.
- B · A dark portrait alcove with one worn stone slab, a woven hanging and a fine rim of light. Best for comparing dyes.
- C · A real overlook above the harbour with moving water behind the character. Most immersive, also the highest loading cost.

### 4 · Bring Cairnmoor up to the other areas
[Arrival](moor_arrival.png) · [raid](moor_retake.png) · scripts/levels/cairnmoor.gd, scripts/zone/event_structure.gd. **Large.** Flat patches, hard walls and solid-colour roofing break continuity. Medium gameplay risk around event sightlines. Medium frame risk from vegetation.
- **A · Recommended.** Dress the road, shelter and standing stones first. Match the existing heath using peat, broken drystone, grass and low thatch. Leave the central fighting ground open.
- B · Start at the perimeter with layered headlands, a visible sea and a moving squall. Interiors stay sparse for longer.
- C · Build reusable settlement pieces first. Repeat woven fencing and turf roofs at event sites, with different damage at each.

### 5 · Put the Oathtree in charge of Hawmoor’s silhouette
[Entry](views/hub_arrival.jpg) · [plan](views/hub_aerial.jpg) · scripts/scenery/runewick_scenery.gd. **Large.** Straight roofs frame a row of similarly bright portals. There is no equally strong living focal point. Medium navigation and shadow cost risks. Preserve all routes.
- **A · Recommended.** Put an old, wind-bent trunk beside the path and reach a long branch above the square. Small red berries and a few faded ribbons catch the sun. Keep the roots outside player space.
- B · Frame the portals with a split trunk. The player sees the destinations through a natural arch.
- C · Set a broad pale crown behind the roofs. Its silhouette guides players from the quay while the square stays open.

### 6 · Give Saltgrave a memorable first image
[Approach](dungeon_start.png) · [closer](views/barrow_cove_ships.jpg) · scripts/scenery/saltgrave_scenery.gd and saltgrave_starts_scenery.gd. **Large.** The arch, ribs and wreckage compete. The broken court needs its bell. Medium gameplay risk if pulls or water edges are obscured. Low frame risk with one simplified mesh.
- **A · Recommended.** Half bury a cracked green bronze bell at the surf line, mouth facing the approach. A bright exposed lip draws the eye to the water.
- B · Lodge the bell high against a ruined round tower, visible beyond the first pack.
- C · Place it sideways on the dry shore. Make a dark hollow with a single shaft of sunlight through a fracture. Keep it outside the walkable area.

### 7 · Give the clear screen room for rewards
[Clear](cleared.png) · scripts/ui/hud.gd::_build_summary, scripts/dungeon/dungeon_run.gd:455. **Small.** In the fast run the long loot list reaches the bottom edge behind the bar. Medium input risk if the player cannot scroll. Negligible frame risk.
- **A · Recommended.** Bound the panel above the bar. Pin time and best reward, then scroll the remaining rows with mouse or controller.
- B · Split the report into results and loot tabs with a visible item count.
- C · Show three highlights and a button for the full ledger by the exit.

### 8 · Make hits look like contact with a surface
[Bolt](bog_lightning_stone_vs_peat.png) · [spender](yard_spender.png) · scripts/core/fx.gd, scripts/feel/feel.gd. **Medium.** The narrow zigzag stays uniform and the cast peaks in a white ball. Low timing risk if damage events stay untouched. Medium frame risk in a group.
- **A · Recommended.** Taper the main arc, fork only near impact and send a small fan of water or grit away from the contact. Limit secondary sparks per frame.
- B · Use one sharp flash on the struck surface followed by a fading afterimage. Quieter and cheaper.
- C · Give schools distinct trails. A short wet reflection for lightning, falling dark flecks for grave magic, leaf dust for healing. Limit these to signature casts.

### 9 · Separate friendly ground effects from danger
[Boss cone](brannoc_fight.png) · [Knight field](knight_rot_field.png) · [Seer circle](seer_ogham_stone.png) · scripts/core/telegraph.gd, scripts/combat/ground_zone.gd. **Medium.** Blue and red fills overlap at the player’s feet. Friendly effects can carry less ink. High gameplay risk if an exact border shifts, low frame risk.
- **A · Recommended.** Keep enemy edges solid and uninterrupted. Give friendly effects a broken inner ring and a clear center.
- B · Use small inward-facing leaves at the friendly perimeter. Retain a fine continuous boundary.
- C · Reduce friendly fill only where danger is active. This needs more rendering work and testing across all palettes.

### 10 · Give menus a shared material and type hierarchy
[Shop](hub_vendor_window.png) · [bench](carving_preview.png) · [controls](settings_tab_2_controls.png) · scripts/ui/game_window.gd, settings_menu.gd, scripts/hub/hub_window.gd. **Medium.** Similar dark rectangles make headings, choices and results feel nearly equal. Medium risk of text clipping, low frame risk.
- **A · Recommended.** Ink-dark panels with a thin aged-brass rule, a single original heading style and larger plain text. Anchor the action directly below the choice.
- B · A pale folded ledger for shops and crafting, with charcoal text and ink stamps. Higher contrast change coming from dark locations.
- C · A minimal smoked panel with no ornament. Use generous space and one gold selection line throughout.

### 11 · Make abilities identifiable when small
[Grid](loadout_screen.png) · [small HUD](settings_ui_scale_75.png) · data/ui/ability_art.tres, scripts/ui/ability_icon.gd. **Medium.** Similar blue and gold frames repeat across rows. Fine interior lines shrink first. Medium recognition risk, negligible frame risk.
- **A · Recommended.** Cut a larger empty shape into each busy symbol. Make a bolt, branching arc and orb recognizable as different black silhouettes. Keep category outlines.
- B · Make a separate simplified bar version. Keep the detailed drawing in the menu.
- C · Draw small original woodcut scenes for signature skills only. Test them in grayscale before expanding.

### 12 · Give the yard one unmistakable training landmark
[Range](views/yard_sparring.jpg) · scripts/models/dummy_model.gd, scripts/scenery/yard_scenery.gd. **Medium.** Round targets repeat at much the same height. Medium targeting risk, low frame risk if weaving is baked.
- **A · Recommended.** Put a tall wicker giant behind the row and give ordinary dummies straw shoulders with worn strike patches.
- B · Bend the giant over a timber brace at the field edge to frame the path.
- C · A hollow woven figure with daylight between its ribs, using a simple distant version. Check for flickering fine lines.

### 13 · Separate weapon, armour and fabric finishes
[Knight](cosmetics_knight.png) · [lineup](cosmetics_lineup.png) · scripts/models/surfaces.gd, tools/make_surfaces.py, tools/blender/kit.py. **Medium.** Blade and shoulder highlights blend together at preview distance. Apply to incoming gear only. Low gameplay risk, low frame risk using existing maps.
- **A · Recommended.** Sharpen light along the working blade edge. Give wool a soft broad response and leather a narrow rubbed band at the grip.
- B · Use one restrained colour accent at the hilt and darken the scabbard to separate the weapon from the outfit.
- C · Bake wear where straps cross, hands grip and hems touch mud. More convincing close up, less visible while running.

### 14 · Ground the scenery at paths and shorelines
[Stalls](views/hub_market.jpg) · [coast](views/barrow_brannoc.jpg) · scripts/scenery/props.gd, assets/scenery/land.gdshader. **Medium.** Several props meet clean, similarly coloured ground. Low gameplay risk outside paths. Medium frame risk from excessive transparent cards.
- **A · Recommended.** Blend darker compressed earth beneath stall feet and a tide stain around beach debris using existing materials.
- B · Place physical clusters of short grass, pebbles and caught weed on only the sheltered side of props.
- C · Tell a story with wear. Give the merchant cart two thin wheel tracks and the bell a shallow drag scar.

### 15 · Break the rhythm of underground corridors
[Halls](views/hollow_halls.jpg) · [stair](views/barrow_stair.jpg) · scripts/scenery/wispmire_scenery.gd and saltgrave_scenery.gd. **Small.** Equal arches recede like a repeating stamp. Low gameplay and frame risk if only tint and high surfaces change.
- **A · Recommended.** Alternate mineral staining, damp joints and a dry pale keystone across existing spans.
- B · Make one bay a landmark with roots curling through the ceiling and a few fallen petals.
- C · Add one weathered relief high above each exit. Use the court’s own motifs and keep floor warnings clear.

## Cleanup and provenance

[File inventory](inventory.tsv) lists tracked art, file sizes, image dimensions, embedded mesh and clip counts, and source paths. Source rows are a locator, not a verdict on code. The category verdicts above govern how assets are used.

- **Duplicate check.** SHA-256 comparison of 183 JPG, 29 PNG, 27 GLB and one SVG found no exact matches. That includes 31 documentation JPGs and the spec illustration. Similar materials in assets/scans/ and assets/textures/surfaces/ serve different pipelines. Do not merge them by name.
- **Unused candidates.** No scan model folder name or scenery shader filename was missing from the script/source search. Dynamic loading and generated placements make that a weak usage test. No confirmed safe deletion. The 31 docs/screenshots/ images include older mannequin, arena and cosmetic views. Archive as historical or replace the current-facing ones after the model handoff. Keep them out of runtime exports.
- **Size review.** 67 images are 2048 square, 86 are 1024 square, 26 are 512 square and one is 256 square. The leaves atlas is 5,638,277 bytes. Test a 1024 copy at canopy distance and check alpha edges before deciding. The three outgoing hero GLBs are 6.66–7.53 MB each. Use that as a comparison for the next export. File bytes do not measure GPU memory.
- **Geometry.** The scenery capture reported 1,474 draw calls and 5,706,982 triangles at barrow_cove versus 623 and 1,187,221 at yard_arrival. These are reported view totals, not unique polygons or frame rates. Check distant cliffs and repeated props in a profiler before adding dense vegetation. Keep the existing Extra scenery switch.
- **Rights.** assets/scans/SOURCES.md states CC0 1.0 and lists sources. tools/scans.json and tools/fetch_scans.py are the source trail. tools/blender/, tools/make_surfaces.py and tools/make_scenery_grain.py provide local generation paths. No standalone third-party font found. No tracked general LICENSE file seen. Public visibility does not establish reuse terms for original art, icon.svg or documentation images. I did not independently verify each provider page or authorship. Use only original art or individually documented CC0 material.

## Quick wins

Estimates are for one focused change and a visual check, excluding review and merge. Each is independent.

| Time | Change | Check |
|---|---|---|
| 20 min | Shorten the visible range of the square’s secondary headings in scripts/levels/runewick.gd | Walk from the quay and retain the closest prompt |
| 25 min | Reduce the central white flash on the spender in scripts/core/fx.gd | Keep the hands visible against snow and dark water |
| 30 min | Raise the 11 px mana label one size in scripts/ui/hud.gd | Test 75% and 130% scale |
| 35 min | Darken the preview background and mute both strips in scripts/ui/character_stage.gd | Check dark hair and light armour before the full rebuild |
| 40 min | Simplify the two busiest bolt symbols in data/ui/ability_art.tres | Compare the bar in grayscale |
| 45 min | Put a height limit and scrolling on the results text | Repeat a long loot roll and check the exit instruction |

## Protect these strengths

Keep the warm harbour reflection and cold ridgeline, the airy training field, Saltgrave’s changing water colour and Wispmire’s contrast between warm lanterns and cold mist. Keep player routes and clear boss floors. Preserve the distinction between the three class outlines, the existing camera rotation on the preview, the warning symbols and all three colour palettes. Keep the separate school colour and ability type frame. Preserve help toggles, tooltip enlargement and UI scaling.

## Evidence limits

I reviewed the first player-camera captures before the closer scenery studies, checked texture thumbnails and GLB contents, and compared source paths. The staged shots in views/ can show labels or near-camera objects differently. The 1600 × 900 runs were supplemented by a 1280 × 720 accelerated Saltgrave run. Shared screenshot names could be refreshed by the faster run. The regular run captured Brannoc and reached the stone circle before the frame limit. The accelerated run cleared all three bosses in phase one. Do not infer later-phase readability from it. The build test failed with a forced Knight and passed with its expected Stormcaller. The cosmetics test was relaunched from character creation after an incorrect yard start. Godot reported cleanup warnings at exit. These observations are not a gameplay regression verdict.

No live network group, weak-laptop benchmark, every outfit combination, every attack frame, all weather states, complete animation playback or pending model branches verified. No interactive Blender inspection. Some panels were reviewed through files only, including party controls. No claim that every shader variation, cosmetic or one of the 95 icons was inspected individually in play.
