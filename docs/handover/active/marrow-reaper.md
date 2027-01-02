# Marrow Reaper and six companion loadouts

Review on chatgpt/marrow-reaper, based on chatgpt/captain-materials 453e08b65741187e8b5eb998b8fadaaf7fcae0d8 (#186). New worktree. No changes to the prior checkout. Draft PR against #186. No merge authorized.

Owner requested playable versions of the bone glaive and collection. These original procedural models are starter cosmetics for review. Preserve existing relic IDs, attack timing, reach and rewards. Two Captain sabres share the Ghost Pistol. No new dual-wield mechanics. Weapon Lab > R > R through X > Y, or Wardrobe > Weapon. See [gallery](../../../specs/first-person-view/legends/relic-7.png), [second page](../../../specs/first-person-view/legends/relic-8.png), [Captain](../../../specs/first-person-view/legends/relic-9.png). No prior versions of these items.

Godot 4.8 Forward+ on Windows. Empty room with --autotest=legend_gallery --relic-plates --legends-only rendered three pages. Training Yard --autotest=relic_drop --first-person --legend-photos with --class=barrow_knight and --class=wreck_captain both exited 0. Captured each new item and checked world effects and family or pistol. The existing attack check hits with the boss reward after cycling starter weapons. Initial missing WeaponLook errors corrected. Earlier headless runs reported resource leaks on exit. Direct gallery capture stalled, so Weapon Lab now uses the empty room test host.

Next review the cropped perspective of the Reaper head and the amber core, sculpt more organic bone and ornamental details, test swings and multiplayer, run full CI before merge. Compare against the latest shared branch after #186 lands. No external assets needed.
