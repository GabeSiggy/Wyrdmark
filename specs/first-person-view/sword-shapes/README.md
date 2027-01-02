# Greatswords | grey review

Step 3 of the weapon audit. Original procedural designs in tools/blender/sword_studies.py, with shared centimetre geometry in clay_forms.py. The reference direction is a damaged, open double blade and a dragon with a solar heart. No third-party meshes, images or textures are included. The grey meshes remain opt-in. Both sword IDs now use an upright guard in normal play as well. The Knight raises his forearm and keeps the blade out to his right. The pose fades out for the existing attack, with no changes to damage or timing.

## Ember Sentence

The owner approved this silhouette for the first material pass.

![Ember profile](ember_sentence.jpg)
![Guard detail](ember_sentence-joint.jpg)
![Player view](ember_sentence-eye.jpg)
![Front, side, guard, tip](ember_sentence-poses.jpg)

## Sunshard

The owner approved the balanced profile. Both flares now reach 31 cm from center. The lower jaw tusks echo the crown. The game export turns the model 180 degrees around the grip so the eye sockets sit to the right of the blade in first person. The studio profile keeps the dragon upright.

![Sunshard profile](sunshard.jpg)
![Dragon](sunshard-joint.jpg)
![Player view](sunshard-eye.jpg)
![Front, side, guard, tip](sunshard-poses.jpg)

## Five shape checks

| Goal | Correction in this study | Remaining review |
|---|---|---|
| Chewed-up metal | Staggered missing bites and two hooked ends with different lengths | Check the size of the inner barbs |
| Layered structure | Added locking teeth, proud pins and two raised lips around the open spine | Cinder needs heat and a less regular rhythm |
| A creature biting the blade | Deepened the orbital cut, built up brows and added swept gill plates | Horns overlap the face at rest in first person. Check facial contrast with the materials applied |
| A connected solar guard | Extended the rays into the throat and crystal and set the pins deeper | Separate the crystal from the jaws in material and light |
| Clear combat view | Raised the world and first-person guards, removed the preview-only angle and added vertical alignment checks | Review the lower right obstruction during recovery |

The Knight uses the existing greatsword attack and trail. Nothing here measures production mesh cost or changes collision. If approved, finish Ember first with dark iron, heat inside the open spine and heavy settling motion. Then fit the solar crystal, gold and molten pulse to Sunshard. Bake from high detail onto separate game meshes. Check idle, swing, contact and recovery again in dungeon light before shipping.

## Reproduction

Use Python with bpy 5.3 from the repo root. Keep the output in the ignored folder.

```
python tools/blender/sword_studies.py .godot/sword_shapes
godot --windowed --resolution 1600x900 --fixed-fps 30 --quit-after 420 res://scenes/salt_court_trial.tscn -- --autotest=sword_shapes --class=barrow_knight --first-person --armory --wide-cuts --knight-contact --room=senan --lockkeeper --movie
godot --windowed --resolution 1600x900 --fixed-fps 30 --quit-after 420 res://scenes/training_yard.tscn -- --autotest=sword_shapes --class=barrow_knight --first-person --armory --wide-cuts --knight-contact --target --movie
```

Repeat both with --sun appended. Use an isolated test profile because the fixture equips a cosmetic. The test writes four seconds of numbered frames per scene into .godot/sword_shapes under each item name. The training run asserts a damage event. Dungeon footage is for visibility and motion only.
