# Glassmere party practice

Use identical copies of this branch and Godot 4.8. The practice rooms use the Training Yard and existing party networking. They do not award gear or complete a dungeon.

1. On Windows, extract the project and double-click **Launch Glassmere Party.cmd** at the project root. Put the standard Godot 4.8 executable beside the launcher or set GODOT to its full path if it is outside the default Downloads folder. The first asset import can take several minutes.
2. Choose Stormcaller, Barrow Knight or Ogham Seer. In the Training Yard press **O**. One player clicks **Host**. Friends on the same trusted LAN type the host's LAN address into **Host address** and click **Join**. Use different player names. Wait for everyone to appear. Close the panel with **O**.
3. The host presses **F12**, then **1–5**. Only the host can travel. New players join in the yard. The host can press **F12** in a room to bring everyone back. A party wipe restarts that room.
4. Use normal abilities. Click a target or cycle with Tab. Hold left click within 12 m of the selected enemy or objective for a supplementary attack. Keep the camera out of mouselook for that attack.

| Key | Fight | What to watch |
| --- | --- | --- |
| 1 | Widow Under the Loom | Dodge silk lanes. Below 55% she climbs. Break both knots to ground her. |
| 2 | Briar Hart | Sidestep charges. Destroy both briars, or cross to the far side through a broken half before time runs out. |
| 3 | Nessa of the Gale | Leave both arms of the wind cross. Break the vane to cancel the next blast. |
| 4 | Hollow Kiln | Leave the burning circle. Seal both vents while the trunk is protected. One remaining vent deals reduced damage. |
| 5 | Last Orchardist | Frozen leaves warn of a delayed strike. Cut a branch and gather in its pale green circle before the thaw. |

Temporary silhouettes and shared woodland floor for fights 2–5. The solo Forge cellar hunt stays separate. This build changes the co-op protocol so older clients will need the same revision.

For other platforms, import with `godot --headless --path . --import`, then run `godot --path . res://scenes/training_yard.tscn -- --autotest=workshop --class=stormcaller` from the project root.

## Local regression check

Start the host, then the friend in another terminal. The test host only binds to loopback. The script shortens timers, forces a wipe, sends synthetic hits through regular enemy networking and checks each victory and return trip.

```
godot --headless --path . -- --autotest=glass_party --port=24751 --name=Host --host
godot --headless --path . -- --autotest=glass_party --port=24751 --name=Friend --join=127.0.0.1
```
