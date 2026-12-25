# Camera research: WoW's action camera and Dark Souls

Done 2026-12-25 for `specs/action-camera/spec.md`. **Sourced** numbers were read at the link. **Estimate** means we worked it out or chose it.

## What could not be found

- The exact values WoW sets when you type `/console ActionCam basic` or `full`. The wiki page that likely has them couldn't be opened from here.
- What WoW's shoulder offset is measured in. We treat 1 as about 1 metre (**estimate**).
- The camera values the finished Souls games really use. The numbers below are the defaults in the games' data format, as mapped by modders.
- Any source for the Souls games' resting angle, or for where the character sits on the screen.

## World of Warcraft (sourced)

From the game's own settings list [1] unless marked.

| Setting | Default | What it does |
| --- | --- | --- |
| `test_cameraOverShoulder` | 0 | Moves the camera sideways |
| `test_cameraDynamicPitch` | 0 (off) | "Adjust camera pitch according to zoom distance for a more cinematic view" |
| `test_cameraDynamicPitchBaseFovPad` | 0.4 | "Fraction of screen height to keep feet below" |
| `test_cameraTargetFocusEnemyEnable` / `StrengthYaw` / `StrengthPitch` | 0 (off) / 0.5 / 0.4 | Turns the view toward your target |
| `test_cameraHeadMovementStrength` | 0 (off) | The camera follows the character's head |
| `cameraFov` | 90 | Field of view. The list doesn't say if it is across or up and down |
| `cameraSavedDistance` / `cameraSavedPitch` | 5.55 / 10 | Starting distance and angle. Yards and degrees are our reading |
| `cameraYawSmoothSpeed` | 180 | How fast the camera swings back behind you. Degrees a second is our reading |
| `cameraSmoothSmartMoveFactor` / `IdleFactor` | 1 / 0 | Swings back while moving, not while standing still |

Presets in the popular DynamicCam addon use a shoulder offset of 1.0 to 1.5, and a distance of 5 to 14 [2].

## Dark Souls and Elden Ring

Both games' data formats list the same defaults [3][4]: distance **4**, **up-and-down field of view 43°**, camera point **1.42** above the feet, pitch limit **-40°**, lock-on range **15**. There is no sideways offset, so the camera is probably centred behind you (our reading).

## What Wyrdmark uses

| Number | Value | Where it comes from |
| --- | --- | --- |
| Distance | 4.5 m (wheel: 3 to 8) | **Estimate**, between Souls' 4 and WoW's saved 5.55 yards (5.1 m) |
| Shoulder offset | 1.0 m right | A DynamicCam preset's value, with 1 read as 1 metre. Puts you about 13% of the screen's width left of centre |
| Camera point height | 1.5 m | **Estimate**, near Souls' 1.42 |
| Field of view, up and down | 50° | **Estimate**. Wider than Souls' 43° so you still see ground warnings |
| Resting angle | 10° down, then the view tilts up 4° | The 10 is WoW's saved pitch. The 4 is an **estimate** |
| Follow delay | 0.12 s | **Estimate**. Kept short so the crosshair stays steady in a fight |
| Drift back behind you | 60° a second (slider: 15 to 240) | **Estimate**. A third of WoW's 180, because Gabriel asked for slow |

## Sources

1. https://raw.githubusercontent.com/Ketho/BlizzardInterfaceResources/live/Resources/CVars.lua
2. https://raw.githubusercontent.com/Mpstark/DynamicCam/1.0.3/Presets.lua
3. https://raw.githubusercontent.com/soulsmods/Paramdex/master/DS1R/Defs/LockCamParam.xml
4. https://raw.githubusercontent.com/soulsmods/Paramdex/master/ER/Defs/LockCamParam.xml
