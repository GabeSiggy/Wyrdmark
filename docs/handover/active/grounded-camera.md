# Player tracking and ground contact

Branch chatgpt/grounded-camera from chatgpt/sandbox 1c2083b. Isolated from the distributed build and the encounter work. Owner reported excessive camera drift during movement and jumps, and feet gliding over terrain.

## References and decisions

- [WoW camera follow settings](https://warcraft.wiki.gg/wiki/CVar_cameraSmoothStyle) distinguish never adjusting, horizontal adjustment and movement-dependent correction. Keep manual aim separate from camera follow. The existing jump keeps takeoff momentum, so turning midair can change facing independently of travel.
- [WildStar ActionControls](https://github.com/Blaaznar/ActionControls) is a community addon demonstrating camera lock and cursor mode. It does not establish the original game's internal jump parameters. Neither reference provides a measured vertical smoothing constant.
- [Godot AnimationTree](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html) supports separate playback rates on animation branches. Drive grounded stride from actual post-slide travel. Reduce the minimum pace multiplier for slows. Avoid freezing moving legs on weapon contact.
- [Godot TwoBoneIK3D](https://docs.godotengine.org/en/stable/classes/class_twoboneik3d.html) is a possible next step for foot placement. Sample heel and toe heights only in stance, use a knee pole and limit pelvis correction. Fade constraints before takeoff. Test uneven stairs, slopes, heels at ledges and moving platforms before adopting it. No per-foot IK in this change.

## Tuning and checks

At 6.5 m/s the old 120 ms smoothing could leave the pivot roughly 0.78 m behind during steady travel. X/Z are now immediate. Vertical time constant 55 ms, 55% of that while airborne, maximum lag 0.14 m. Floor snap 0.22 m. These are proposed values. No change to collision layers, jump impulse, attack cadence or the network protocol. Remote proxies continue to use interpolated velocity.

Run bash tests/check.sh unit controls action-storm action-captain. Test AC4 at 30, 60 and 144 fps. In person, compare strafe reversals, jumping into turns, pushing against a wall and descending ramps in both camera modes. Check with the encounter agent before merging concurrent class_model.gd changes. No local-only assets required.
