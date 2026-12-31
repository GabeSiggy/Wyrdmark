# Relic Armory review

Branch `chatgpt/relic-armory` follows #179 at 45186bf, now merged to `chatgpt/sandbox` at 204a806. [Design, controls and sources](../../../specs/first-person-view/relic-armory.md). The owner requested oversized fantasy weapons. The court themes and selection of the Knight and Stormcaller for this preview are proposals.

Godot 4.8 on Windows passed all 15 individual yard runs with `--armory --first-person --cast-gestures --relic=N` and the corresponding Knight contact or Stormcaller cast tests. Use the relic-knells and relic-autumn commands from tests/check.sh for the two templates. All 11 focused regressions passed, including the headless gallery. Ring Street checks covered 3, 9 and 5. The first attempt at the light shader exposed a GDScript type error, corrected before rerunning. The long polearm carry was adjusted after reviewing gameplay.

Render all three sheets with `godot res://tools/review/relic_gallery.tscn -- --relic-plates` and look under .godot for relic-0 through relic-2. The video and plates outside Git are review exports. No extra local assets are required. Check human feedback on reach, visibility and offhand motion before expanding beyond solo previews. The full suite and live multiplayer remain unverified on this branch.
