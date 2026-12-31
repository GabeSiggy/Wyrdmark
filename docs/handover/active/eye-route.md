# Eye-level movement · REVIEW · M2

Director requested P0 Days 2–3 while keeping the multiplayer test separate. FP1.6 on chatgpt/eye-route stacks on chatgpt/knight-first-person 5744dc9 (#131), itself based on #128. Follow that order. No changes to tonight's build. No merge authorized.

Godot 4.8 stable on Windows, code 3ee48144524ef90bdc898b973ec3226643520cd9. Compare Cameras.cmd starts the manual 90-second drill. Choose either view. Use X after finishing and Enter to restart. No hero contact timing override. The test uses the existing Yard, LayoutKit stairs, Knight, standard reticle selection and normal attack rules. Switching to first person retains pitch. Fresh first-person starts still look level.

Run bash tests/check.sh eye-view eye-start eye-route-first eye-route-third knight-contact action-knight eye-route-input. Six targeted groups passed together and eye-route-input passed separately. Both rendered passes reached 1.506 m, landed, regained the target after the menu and registered five dummy hits. First-person sampled eye displacement rounded to 0.0000 m. Automated aiming adjusts during the approach. Comfort and manual precision require a player.

For footage use the two route commands from tests/check.sh with a window, Forward+, --fixed-fps 30 and --route-film after the separator. Use fresh sibling folders route-first-frames and route-third-frames. The local Director Review MP4 and browser viewer are outside Git. No external assets required. Compatibility movie capture crashed on this workstation. Direct frame capture worked.

Next compare comfort, near-wall visibility, and the first readable gallery cue from both perspectives. Check the early damage readout in the normal melee timing before changing combat. Await director feedback and CI. This route does not measure Senan or Steam.
