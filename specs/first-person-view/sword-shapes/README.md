# Greatswords | equipped review

Step 3 of the weapon audit. Original procedural designs in tools/blender/sword_studies.py, with shared centimetre geometry in clay_forms.py. The reference direction is a damaged, open double blade and a dragon with a solar heart. No third-party meshes, images or textures are included. The equipped models use the [baked surface sets](../../../assets/models/forged-swords.md). The grey meshes remain opt-in. Both sword IDs now use an upright guard in normal play as well. The Knight raises his forearm and keeps the blade out to his right. The pose fades out for the existing attack, with no changes to damage or timing.

## Ember Sentence

The owner approved this silhouette for the first material pass.

![Ember in the hall](ember_sentence-finished-eye.jpg)
![Equipped, both angles and details](ember_sentence-finished-poses.jpg)

![Ember profile](ember_sentence.jpg)
![Guard detail](ember_sentence-joint.jpg)
![Player view](ember_sentence-eye.jpg)
![Front, side, guard, tip](ember_sentence-poses.jpg)

## Sunshard

The owner approved the balanced profile. Both flares now reach 31 cm from center. The lower jaw tusks echo the crown. The game export turns the model 180 degrees around the grip so the eye sockets sit to the right of the blade in first person. The studio profile keeps the dragon upright.

![Sunshard in the hall](sunshard-finished-eye.jpg)
![Equipped, both angles and details](sunshard-finished-poses.jpg)

![Sunshard profile](sunshard.jpg)
![Dragon](sunshard-joint.jpg)
![Player view](sunshard-eye.jpg)
![Front, side, guard, tip](sunshard-poses.jpg)

## Five comparisons with the approved direction

| Issue seen in review | Change |
|---|---|
| Ember needed a deep opening between its two chewed blades | Recessed the hot spine between riveted rails and overlapping iron arches |
| Smoke obscured the Ember guard | Reduced the haze count from nine to three and shrank the particles |
| Sunshard had a smaller lower flare | Matched the flares and added opposing jaw tusks |
| The solar core showed repeating bright stripes | Broke up the incandescence with the baked heat mask, surface variation and moving dark inclusions |
| The new dragon eye was low in the first-person frame | Raised the solar grip and moved it slightly away from the camera. The brow still shades part of the eye |

Both use the existing Knight sweep and their own existing trail and impact styles. Ember adds dragging hide ends and a red cinder pulse. Sunshard's crystal expands slightly on the swing and sheds gold motes. No damage, collision or timing changes. The review fixes the first-person camera at 80 degrees vertical to match the separate camera draft.

## Reproduction

Run from the repo root after import. Only the optional --clay comparison needs the Python command.

```
python tools/blender/sword_studies.py .godot/sword_shapes
godot --windowed --resolution 1600x900 --fixed-fps 30 --quit-after 420 res://scenes/salt_court_trial.tscn -- --autotest=sword_shapes --class=barrow_knight --first-person --armory --wide-cuts --knight-contact --room=senan --lockkeeper --movie
godot --windowed --resolution 1600x900 --fixed-fps 30 --quit-after 420 res://scenes/training_yard.tscn -- --autotest=sword_shapes --class=barrow_knight --first-person --armory --wide-cuts --knight-contact --target --movie
```

Repeat both with --sun appended. Use an isolated test profile because the fixture equips a cosmetic. The test writes four seconds of numbered frames per scene into .godot/sword_finish (or .godot/sword_shapes for clay) under each item name. The training run asserts a damage event and checks the equipped flash and cooldown. Dungeon footage is for visibility and motion only.
