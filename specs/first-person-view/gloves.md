# First-person glove study

Gabe wants each class to have its own hands and gloves. Existing handling and contact stay authoritative.

- FG1 Given a first-person player, when the weapon is equipped, render a class-specific rig even if the world model borrows another class's skeleton. [Guess] Knight articulated plate, Stormcaller silver-stitched slate, Seer leafwork and antler, Captain tarred leather and rope, Binder velvet and mourning rings.
- FG2 Given a grip, when the weapon or pose changes, preserve its transform, wrist, socket and fifteen digit joints. Use the same Stormcaller skin on the casting hand. Leave physics, attack times, hit tests and network rigs alone.
- FG3 Verify five class launches, weapon attachment and existing Knight and Stormcaller regression tests. Compare the same first-person yard frames before and after.

Rebuild from the root with Blender 5.3 bpy and Python 3.13 by running tools/blender/eye_arm.py with each of --knight, --storm, --seer, --captain and --binder.
