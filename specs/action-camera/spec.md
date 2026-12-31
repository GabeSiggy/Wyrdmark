# Spec: cinematic action camera

Added 2026-12-25. Gabriel asked for an action camera that feels cinematic, using WoW's action camera numbers and close to Dark Souls. The research, with sources, is in `docs/camera-research.md`. \[Guess\] marks a call made without Gabriel.

## Words used here

- **Action camera:** the mode on **V** where the mouse always steers and you aim with the centre crosshair.
- **Pitch:** how far the camera looks up or down.
- **Field of view:** how wide the camera sees, in degrees. Smaller feels closer and more like a film.
- **Shoulder offset:** how far the camera sits to one side, so your character isn't in the way of the crosshair.

## Overview

Press **V**. The camera glides down, closer and over the right shoulder. It tracks lateral movement directly and softens small vertical changes. Press **V** again and your normal view comes back exactly as it was. The short camera switch during aimed abilities keeps the normal framing, so the view doesn't jump in and out in every fight. \[Guess\]

## Requirements

- **AC1 Cinematic framing.** GIVEN the action camera is switched on with V, THEN the camera blends to its own distance, shoulder offset, height, field of view and tilt. WHEN it is switched off, THEN the normal framing and zoom come back.
- **AC2 Your choice.** GIVEN "Cinematic action camera" is off in Esc > Camera, THEN V keeps the normal framing, as before.
- **AC3 Own zoom.** GIVEN the cinematic view, WHEN the mouse wheel turns, THEN only the cinematic distance changes, inside its own limits.
- **AC4 Grounded follow.** Follow horizontal motion without delay. Smooth small height changes for 55 ms (time constant), shorten that time in the air, and cap the height error at 14 cm. Snap after teleports.
- **AC5 Not through walls.** GIVEN a wall close to the character's right, THEN the shoulder offset shrinks so the camera stays on this side of it.
- **AC6 Resting angle.** WHEN the cinematic view starts, THEN the camera eases to its resting pitch. Looking up or down with the mouse or stick takes over at once.
- **AC7 Numbers are data.** Every number lives in `data/tuning/camera_tuning.tres`.

It changes only the view: no damage, range or targeting rule. Friends in a party don't see it.

## Design

- `scripts/player/camera_framing.gd` (`CameraFraming`): pure blending math, unit tested.
- `scripts/player/camera_tuning.gd` (`CameraTuning`): the numbers.
- `scripts/player/player.gd` `_place_camera`: puts the camera there each frame.

## Tasks

- **AT1** Framing, setting and tests (AC1 to AC7).

## Open questions for Gabriel

1. Should the camera also turn gently toward your target, like WoW's "target focus"? WoW has it off by default. In our action camera the mouse aims, so it would pull against your hand.
2. Should the normal camera get some of this look too?

## Action input revision (AX1–5)
Action steering starts on. V releases the cursor. Left drag and two-button travel apply only with the cursor free. Left clicks never lock targets. Escape opens the menu. These rules supersede earlier camera and binding defaults.
