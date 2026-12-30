# FP4 • First-person hand motion

Gabe requested both Days 4–5 motion studies. Keep FP2 hit timing and FP3 sightlines intact.

- FP4.1 Taper the Knight fingers and rotate the wrist through recovery. A damaging basic hit adds a short kick at the visual crossing. A missed practice swing gets only the normal follow-through.
- FP4.2 Draw the Stormcaller staff using Lightning Bolt's current cast duration. Ease back on interruption. Extend on successful use and keep the head to the right of the reticle.
- FP4.3 [Guess] Try 210 ms for the sword kick and 540 ms for staff extension and recovery. Review at normal speed in the yard. Keep the camera, world rig, network and combat clocks unchanged.

Run bash tests/check.sh knight-contact storm-cast storm-sight. For local FP5 footage at fixed 60 fps pre-create sibling fp5-knight and fp5-storm directories and add --blade-film --m3 to the first two graphical runs.
