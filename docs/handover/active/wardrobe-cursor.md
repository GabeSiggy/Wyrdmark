# Wardrobe pointer

Review on `chatgpt/wardrobe-cursor` based on main `56ab11ed3bd6e3793e77affb98db611ebee1f538` after #183. Updated 2026-12-31. Existing unrelated generated UIDs remain untracked.

The Wardrobe in [cosmetics K7–K13](../../../specs/cosmetics/spec.md) now uses GameWindow for pointer ownership, held-fire cancellation, Escape and teardown. The old visibility toggle left the camera in control. Keep the parent control listening for U while its child panel is closed.

Godot 4.8 passed `bash tests/check.sh wardrobe-pointer controls cosmetics`. The windowed training yard run with `--autotest=controls --first-person --wardrobe-pointer --class=stormcaller` also verified mouse capture. It opens the picker with a click, confirms Still Autumn with Enter and closes with U, then reopens and closes with Escape. No exported build or live party test yet.
