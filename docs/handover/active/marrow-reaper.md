# Marrow Reaper and six companion loadouts

Review on chatgpt/marrow-reaper, based on chatgpt/captain-materials 453e08b65741187e8b5eb998b8fadaaf7fcae0d8 (#186). New worktree. No changes to the prior checkout. Draft PR against #186. No merge authorized.

Owner requested playable versions of the bone glaive and collection. These original procedural models are starter cosmetics for review. Preserve existing relic IDs, attack timing, reach and rewards. Two Captain sabres share the Ghost Pistol. No new dual-wield mechanics. Weapon Lab > R > R through X > Y, or Wardrobe > Weapon. See [gallery](../../../specs/first-person-view/legends/relic-7.png), [second page](../../../specs/first-person-view/legends/relic-8.png), [Captain](../../../specs/first-person-view/legends/relic-9.png). No prior versions of these items.

Godot 4.8 Forward+ on Windows. Empty room with --autotest=legend_gallery --relic-plates --legends-only rendered three pages. Training Yard --autotest=relic_drop --first-person --legend-photos with --class=barrow_knight and --class=wreck_captain both exited 0. Captured each new item and checked world effects and family or pistol. The existing attack check hits with the boss reward after cycling starter weapons. Initial missing WeaponLook errors corrected. Earlier headless runs reported resource leaks on exit. Direct gallery capture stalled, so Weapon Lab now uses the empty room test host.

Next review the cropped perspective of the Reaper head and the amber core, sculpt more organic bone and ornamental details, test swings and multiplayer, run full CI before merge. Compare against the latest shared branch after #186 lands. No external assets needed.

## Replacement shape review after 58e3c31

Only Marrow Reaper is active. Pause for owner approval of the new grey silhouette before sculpt, bake, materials, effects or any other weapon. The prior in-game mesh remains in place pending approval. Run tools/blender/marrow_clay.py with bpy 5.3 and a fresh output directory argument. Generated an editable blend and reviewed clay renders of the replacement, including the revised skull and spine. No runtime changes or game tests in this step. Output is an unscaled-for-rig modelling study in centimetres. Check grip alignment and reach before export.

After approval refine anatomy and worn attachments, bake to a game mesh, author 4K PBR and internal light, idle, swing and contact effects. Show dungeon views in hand and an idle and swing clip, compare five differences to the painting and iterate. No new weapon until approved.

## W1 repair · January 2

Reproduced seven duplicate style failures on the PR 193 weapon records. Added seven new WeaponLook IDs, shader shapes and burst profiles and assigned them on the corresponding .tres records. W1 unchanged. Godot 4.8 local unit suite in the working checkout including pending Reaper work now reports 2625 checks and zero failures. CI on the isolated PR remains authoritative. The approved clay rebuild follows on a separate branch.
