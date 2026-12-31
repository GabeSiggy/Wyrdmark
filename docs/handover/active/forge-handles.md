# Forge • In-place transforms • review

Gabe needs to dress arenas without repeated key taps or losing the original placement. Based on #164 at 609a583, targeting chatgpt/sandbox. Work lives in tools/creative. [Controls](../../../tools/creative/README.md).

[Guess] Default to holding the selected prop in place. Hover uses the same projected bounds as clicking. Alt + wheel cycles overlapping draft bounds. Drag the centre pad in the ground plane, drag arrows for a single axis, or spin the gold ring. Hold arrows, F/V and X/Y/Z or R. Alt adjusts finely, Shift reverses rotation. M toggles pointer movement. Apply or Enter records one edit. Esc restores the original. New placements stay on the cursor. Wall preview accepts rotation and lift. No new save format. Existing group, painting and walk modes stay separate.

Test in Godot 4.8 after import with a disposable data directory.

    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=dressings --verify-dressings

Passed 90 recipes, both wall faces, draft round trips, depth cycling, height hold and release, fine descent, arrow nudges, reversed turn, ring, centre pad, cancellation, apply and undo/redo. First centre pad test failed with nearly level view. Fixed by projecting screen movement relative to camera heading instead of intersecting a near-parallel ray. The overlay displays pick bounds rather than a pixel silhouette. Inspect the screenshot job and test with a real mouse before promotion. No user map or package touched.

## Glassmere selection loop

Retested using the real starter with 188 items plus a barrel at x 23, z -5, six metres above the terrain. Seven vegetation bounds initially won the click. The editor now checks the woody mesh after a vegetation bounds hit and caches its triangle data. Missed bounds remain available at the back of the Alt + wheel list. This still does not attempt pixel-accurate leaf selection. No save schema changes.

    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=glassmere --verify-arena-edit

This ran under fresh profiles on both branches. The barrel was first. Held F and R, key release, no write while previewing, Enter, reload, undo to the original starter hash, text focus and walk mode passed. Real mouse, large-map GPU performance and existing personal drafts remain untested. Use the dedicated WyrdmarkWorkshop profile. Take a named copy before using new keys with an existing draft.
