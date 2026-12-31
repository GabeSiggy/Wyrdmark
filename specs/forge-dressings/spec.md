# Forge | ground clutter and wall hangings

Gabe wants props that suggest how people lived here. A builder should be able to make a deserted quay, a scribe's corner or a flooded burial niche with a few clicks. Existing map starters stay as they are.

- FD1. Given the Forge library, when a builder filters by ground or wall category and searches, then each new object is individually placeable. Include barrels, skeletal remains, stone, bags, books, hanging tools and everyday objects. [Guess] Offer groups as single pieces alongside individual items.
- FD2. Given a modular Wall or Low wall, when a builder points at either broad face with a wall item, then make its front face out and seat the back against the wall even on a rotated or scaled wall. [Guess] Do this in ordinary placement mode, leave free placement on the ground, and support manual adjustment with the existing Move tools. A placed piece remains independent of the wall.
- FD3. Given a draft, when moving, undoing or reloading, then use the same key and transform format, selection and protected areas. Keep old keys intact. No automatic decoration, collision or effects. [Guess] Reuse one mesh per recipe through the existing prototype cache. Cap each at 3,000 triangles and five surfaces. No custom shaders, new lights or third-party assets.

One task covers FD1 to FD3. Test catalog, mesh reuse, geometry limits, placement, picking, protection and draft history in a disposable Forge profile.

- FD4. [Guess] An opt-in Prop Gallery opens through the existing Forge map menu. Its independent local draft offers every new piece once, with a Starter backup for resetting the display. All pieces remain editable. Keep the original maps and indexes unchanged.

## FD5 • Glassmere waterfront and Sunken City streets

Gabe wants more evidence of daily life in both zones. [Guess] Keep all the new pieces available on every map. Offer two sample collections on a fresh Prop Gallery draft. Reuse the placement, caching and storage rules above. Append keys to preserve existing palette order. Do not reseed existing galleries.

- At the left end of the gallery show a fish stall with a catch tray, glass float, crab pot, scales, bollard, oars, fish sign, smoked fish, float garland and tide gauge.
- At the right end show a residential street with a bread basket, soup kettle, repaired boots, wash tub, cloth bench, handcart, laundry, shutter planter, tally slate and hanging pans.
- Test all 60 keys and their footprints. Exercise the new sign and pan rack on opposite faces of a rotated wall. Retain the original wall tests. The new objects are static decoration. None of them adds a vendor, interactable, light or collision.

## FD6 • The last ferry and flood shelter

Gabe wants more material for Glassmere and the Sunken City. [Guess] Suggest a departure interrupted by weather on the quay and a family moving its belongings above the waterline. Add ten pieces per story, including four wall mounts each. Keep independent props useful outside the example. Give each a unique silhouette at eye height. Use no readable modern text. Preserve ordinary placement, existing drafts and the first six bays. Include in gallery and mesh tests and inspect a preview. These objects add no blockers, lights or gameplay.

## FD7 • The ossuary

Use several silhouettes for the remains in the Sunken City. [Guess] Put the four SC2 poses in Forge, together with an animal skull, a bone box and four wall mounts. Reuse the original geometry. Keep the first eight gallery bays and existing layouts unchanged. Test all ten for search, finite bounds, shared meshes and draft round trips. Test placement and picking on both faces of a scaled, rotated wall for all four mounts.

## SC3 • Eaves, walls and paving

Gabe requested working gutters, laundry, balconies and awnings in Forge and on the streets. Reduce visible repetition with compatible wall and pavement styles. [Guess] Five of each, deterministic shuffled bags, common curb widths, unequal-length runs independent of the buildings. Preserve the street footprint, camera, player, enemy and collision rules. Inspect at eye level. Reuse existing placement and draft checks on the combined controls branch.
