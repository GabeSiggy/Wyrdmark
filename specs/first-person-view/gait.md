# FP7 • First-person gait
Gabe requested natural head bob and sway after the FP6 review.
- FP7.1 Given grounded movement, match head and equipment motion to horizontal travel. Stop stepping in air. Absorb landing once and settle at rest.
- FP7.2 Given a strafe or turn, ease in a little sideways weight. Keep pitch, yaw, FOV and the center aim direction fixed relative to input. Preserve the FP1 eye displacement budget below 10 mm.
- FP7.3 Persist independent bob and sway amounts in Camera settings. Zero both for stillness. Keep motion out of third person, flight and inactive views. No change to movement speed or combat timing.
Design and tasks: local camera offset with roll only around the sightline, secondary weapon motion, reproducible training route and settings checks. Defaults provisional.
