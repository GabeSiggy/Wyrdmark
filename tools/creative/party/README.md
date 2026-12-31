# Glassmere party practice

Use the same Steam party ZIP on every PC (wyrdmark-coop-23). Extract it, open Steam and launch Wyrdmark.exe. All five classes are available. The practice rooms use the Training Yard and existing party networking. They do not award gear or complete a dungeon.

1. In Hawmoor press F6 for the Glassmere reveal, F7 for Wispmire, F8 for the bell or F9 for the storm. Esc skips locally. The first approach to the northeast arch also plays the reveal.
2. In town or the Training Yard press O. One player chooses Host with Steam, friends join with their games already open. Wait for everyone to appear. The host enters the Training Yard portal.
3. In the Yard the host presses F6, then 1–6. F6 brings the party back. F12 also works but may trigger a Steam screenshot.
4. Aim with the reticle, use normal abilities, and hold left click for basic attacks. V frees or recaptures the cursor. The older supplemental lock-on strike has been removed.

| Key | Fight | What to watch |
| --- | --- | --- |
| 1 | Widow Under the Loom | Dodge silk lanes. Below 55% she climbs. Break both knots to ground her. |
| 2 | Briar Hart | Sidestep charges. Destroy both briars, or cross to the far side through a broken half before time runs out. |
| 3 | Nessa of the Gale | Leave both arms of the wind cross. Break the vane to cancel the next blast. |
| 4 | Hollow Kiln | Leave the burning circle. Seal both vents while the trunk is protected. One remaining vent deals reduced damage. |
| 5 | Last Orchardist | Frozen leaves warn of a delayed strike. Cut a branch and gather in its pale green circle before the thaw. |
| 6 | Great Sluice | Dodge the key on the gallery. Test the flood swap. |

Temporary silhouettes and shared woodland floor for fights 2–5. The solo Forge cellar hunt stays separate. This build changes the co-op protocol so older clients will need the same revision.

For other platforms, import with `godot --headless --path . --import`, then run `godot --path . res://scenes/training_yard.tscn -- --autotest=workshop --class=stormcaller` from the project root.

## Local regression check

Start the host, then the friend in another terminal. The test host only binds to loopback. The script shortens timers, forces a wipe, sends synthetic hits through regular enemy networking and checks each victory and return trip.

```
godot --headless --path . -- --autotest=glass_party --port=24751 --name=Host --host
godot --headless --path . -- --autotest=glass_party --port=24751 --name=Friend --join=127.0.0.1
```
