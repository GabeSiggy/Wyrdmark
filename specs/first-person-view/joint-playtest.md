# Joint playtest • FP8 and LK19

Gabe asked to combine both agents' work on a review branch.

- JP1 Given the shared checkout, exercise the original trial and experimental Channel Keeper separately. Use the actual first-person controller without copying an older overlay.
- JP2 Given two local clients with identical flags, verify guest key animation and east wheel reversal with the host owning navigation. Keep default encounter selection unchanged.
- JP3 Keep all player, departure, floor seam, Knight, Stormcaller and camera checks. No public build, main update or release protocol change.

Run the existing regression checks and the dedicated encounter probes in tests/joint_playtest.sh. Record tested commit and remaining limits in the shared handoff.
