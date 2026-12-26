# Feature spec: the town compass

Dec 26, 2026 · Gabriel Sigman

## Overview

A thin strip at the top of the screen that shows where the shops and places are. Gabriel's note on the picking board: "Compass should show an icon of the stores and buildings. I want it to be similar to how Skyrims looks I guess. Maybe not too much."

So it is quieter than Skyrim's: no frame, one line on a soft shadow that fades out at both ends, small pale icons, and only one name at a time. Painted signs in town are a separate job (`specs/hollow-courts/spec.md`).

\[Guess\] marks a call made without Gabriel.

## Requirements

- **TC1 The strip.** GIVEN you are in Hawmoor, THEN a thin compass sits at the top middle of the screen with N, E, S and W, and turns with the camera. The Portal Circle is north.
- **TC2 Places.** THEN every shop and place you can use has its own icon, in the direction it lies. It fades in at the edges of the strip.
- **TC3 One name.** WHEN you look nearly straight at an icon, THEN its name and the distance in metres show under the strip. If two are that close together, the nearer one is named.
- **TC4 Not too much.** GIVEN places that stand close together (the portals), WHILE you are far away, THEN they share one icon, and split up when you come near. WHEN two icons would still overlap, THEN the nearer one is drawn on top and the other is dimmed.
- **TC5 Friends.** GIVEN a party online, THEN each friend shows on the strip in their class colour.
- **TC6 Out of the way.** WHILE the compass shows, THEN the target frame sits below it. The compass never catches a click.
- **TC7 Switch.** GIVEN Settings, General, "Show the compass in town", THEN it can be turned off. It is on at first.
- **TC8 Fewer floating words.** WHILE the compass is switched on, THEN the big floating names of whole areas (Portal Circle, Market Row and so on) are hidden. Names on things you use stay, and so does the signpost. Switching the compass off brings them back, so nobody is left without directions. \[Guess\]
- **TC9 Only in town.** GIVEN a dungeon, THEN no compass shows, because Gabriel wants players to be able to get lost there. \[Guess\] A place gets a compass by having markers, so Cairnmoor can get one later.

## Design

| Part | File |
| --- | --- |
| Directions and fading, no scene nodes | `scripts/ui/compass_math.gd` (`CompassMath`) |
| The strip | `scripts/ui/town_compass.gd` (`TownCompass`) |
| A place on it: an icon, a name, and from how far it shows | `scripts/ui/compass_marker.gd` (`CompassMarker`) |
| Sizes, view angle and colours | `data/ui/compass.tres` (`CompassTuning`) |
| Icons, shared with the results screen | `scripts/ui/ui_icon.gd`, `data/ui/icons.tres`, later PNGs in `assets/ui/icons/` |

To add a place: `CompassMarker.add(node, &"icon_name", "Name")`.

## Tasks

1. **TCT1** Directions, fading, grouping and unit tests (TC2 to TC4). Done.
2. **TCT2** The strip, markers in Hawmoor and the switch (TC1, TC5 to TC9). Done.
3. **TCT3** ChatGPT's icons. Open.
