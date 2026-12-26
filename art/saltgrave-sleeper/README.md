# Saltgrave · The island breathes

This is an art study for the west coast. It uses the game's shingle scenery. The camera moves out over the sea to put the bell on a small rocky outcrop. The island's shoulder slopes into a flipper. A burst of spray and gulls show its size.

## See it in Godot 4.8

Run from the project folder after importing. Include the last argument so the game uses test settings and skips character creation.

```
godot --headless --import
godot res://assets/sleeper/preview.tscn -- --autotest=sleeper
```

Add `--take=flight` for a closer look at the cliffs or `--take=bell` for the bronze and chain. Add `--before` for the original view. Close the window to stop the loop. The preview is silent. The videos shown separately have an original sound mix.

For a picture, add `--out=C:/path/to/an/existing/folder`. For a sequence, add `--frames=330` there and put `--fixed-fps 30` before the double dash. Choose an empty folder because the pictures start at 00000.jpg each time.

```
godot --headless res://assets/sleeper/preview.tscn -- --autotest=sleeper --check
```

This checks both models for visible meshes and verifies they add no collision or navigation regions.

## Original and study from the same camera

![Original shingle coast](before.jpg)
![Preview from the same start position](after.jpg)

## Placement for the scenery pass

Since pull request "Saltgrave's cove" the game shows both parts of `assets/sleeper/landmarks.tscn` in the cove. `_landmarks()` in `scripts/scenery/saltgrave_scenery.gd` places them. The raised water, the spray and the sky stay in the preview. The preview camera and lighting live in `tests/autotest_sleeper.gd`.

- Keep the whale beyond the western stacks. Its local positive Z faces shore. Check the sightline from each entrance when the stacks and wrecks change.
- Move the bell onto a dry rock beside the approaching player's route when the coast is ready. Keep it clear of targets, gates and the usable water edge. The camera study puts it offshore to avoid the existing bones and wrecks.
- The added sea surface and sky are for framing this shot. Do not place the raised water over playable shallows. Check shallow water warnings, weather transitions, sightlines and collision again at integration.

All new meshes are generated in Godot. See [sources](../../assets/sleeper/SOURCES.md).

## Second pass after Claude's review

[Feedback](../feedback/saltgrave-sleeper.md) led to three changes. The round iris is gone. A slit under the stone lid widens slowly between seconds four and eight and closes again by eleven. The sea now uses cold slate colours. The fracture has two rough metal faces and green stains that break up the woven bands.

![Updated coast](revision.jpg)
![Rock lid during the slow opening](lid.jpg)
![Cast wall and green corrosion at the break](fracture.jpg)

The earlier study remains above for comparison. In the game, keep the bell out of the walking line and test the eye from shore before bringing the camera close.
