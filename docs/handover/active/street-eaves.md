# SC3 • Street eaves • review

Branch chatgpt/street-eaves from #162 d41958d. Target chatgpt/sandbox. Integrates Forge from #168 522f7ab including #164. No changes to existing personal drafts, default campaign scene, player or package. The only new surfaces are original Godot geometry and a local water shader. [Controls](../../../tools/creative/README.md) and [scope](../../../specs/forge-dressings/spec.md).

Use Walk Sunken Streets.cmd to inspect the two routes. Launch Glassmere Forge.cmd opens the editor. Search the library for the 17 new pieces, including 5 door surrounds and 5 road bonds. The new recipes do not rewrite old galleries. Balconies have no playable collision, and water is fixed-length visual animation with no new gameplay, sound or lights. [Guess] The existing 13 frontages and two roads are the comparison area. Local seed 61422 chooses from shuffled bags with no consecutive repeats. Curbs continue across irregular 5, 7, 4, 6 and 6 metre runs. Paving sits a few centimetres above the existing floor. Check edges, corner trim and awning supports visually.

Tested imported Godot 4.8 Linux with fresh XDG_DATA_HOME for each. All six headless takes passed, level seed 1793407560. The original 84 props kept 3.04 m between their bounds. The 52 ground probes still hit the street. Four flows and two cross-street lines. Dressing and handle suite passed 107 recipes, maximum 2,988 triangles and three surfaces. First herb balcony failed its budget, then passed after reducing foliage. No hardware performance or Steam claims.

    godot --headless --fixed-fps 15 res://prototypes/street_life/streets.tscn -- --first-person --knight-contact --class=barrow_knight --start=shingle --autotest=street_walk
    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=dressings --verify-dressings

The capture workflow records six individual staged walks with HUD and enemies hidden, the real camera and movement input. See the draft for rendering and full CI. The parent integration has known Nine and co-op test failures. No promotion to playtest without review.

## Glassmere integration

Follow-up integrates the same selection refinement as #168 fc51b4b. Use this branch to test the new pieces and controls together. Earlier shots in the [walk workflow](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52828873710) use 097d620. The follow-up changes Forge picking, tests and notes only. The Linux command below passed all four suites in a disposable profile.

    JOBS=2 bash tests/check.sh unit forge-combat forge-dressings forge-arena-edit

For an existing Glassmere layout, close older Forge windows and make a named copy before placing new pieces. Keep old versions for their original drafts. This branch uses the existing Workshop user directory. No player data or local draft is checked into the repo.
