# Lantern Quay • The shared glance

A2 • Keep the five matched views, floor, enemies and exits readable. Lanterns mark the through line, cool light marks the edges. Use a different craft object at each stop. Every nearby worker interrupts the same beat to watch the approaching player and then goes back to work. No combat or movement changes.

[Guess] Treat the gaze as a local haunting. Each party member sees the same residents turn together toward their own camera. A short hold and a long rest prevent repeated triggering. Keep enough motion in the light and water to distinguish the pause from a stalled game. Reuse the existing jobs, bodies, sound bank and Godot skeleton support. Use original procedural materials and props. Follow LF1–8 from Glassmere. Check that a pair lifts its heads together, releases, and stays working during the rest. Compare against --plain-quay on the same branch.

## Reproduce

Run Godot 4.8 from this branch.

    godot --path . res://scenes/salt_court.tscn -- --start=shingle --class=stormcaller --first-person

Approach the pair at the fish rack. The bell starts a shared pause within 4.8 m, followed by a 12 s rest. The crew stays visible within the existing 32 m range. The effect is local to each viewer and uses no network messages. --plain-quay restores #199. --quiet-quay returns to #196 and --quay-baseline removes the full district pass.

See [the life review](quay-life.md) for the recording options. Keep all five cameras for --views and repeat with --plain-quay. The walk moves closer to the net and looks down at the clerk's shadow. Time of day fades back to the city's original light away from the route. The first-person fight uses the same replay, stats and pack. Run bash tests/check.sh quay-life quay-chase salt-city and the six salt-start and three salt-walk checks. Use prototypes/lantern_quay/Benchmark.cmd for the original route. For a direct #199 comparison replace --quay-baseline in that launcher with --plain-quay on a local copy.

## Source

All new props use original Sculpt geometry. The two window silhouettes and floor projection are original shaders. The pose modifier follows the existing HeadLook joint split, with direct alignment to the camera during the hold. The chime reuses Wyrdmark's Street Watch bell at lower pitch. Existing work clips and models are unchanged. No downloaded assets.
