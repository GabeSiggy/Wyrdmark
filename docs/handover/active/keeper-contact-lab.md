# LK19B • ACTIVE • Combined combat lab

Gabe wants one build of encounter and player work to test together, paired first-person footage and the other agent assigned to player-side contact. [Spec](../../../specs/lockkeeper/contact-lab.md). Target chatgpt/sandbox at 1c2083bebc03d0c4baf706276055453835cd12a4. Treat chatgpt/combat-lab-integration as an isolated review snapshot. Do not merge this composite automatically or package it for friends.

## Provenance

- Player base #145 b1476d055d05ed0b3b010021763d9cb58a7b0584, including #144, #142, #141 and their dependencies. Player movement, combat, timing, camera, HUD, arms and spell logic kept as supplied.
- Replay of encounter #143 11755af2ea4faf7e7739762511d8bdc082b560ee on that common sandbox base. Includes #132, #133, #137, #139 and #140. LK19 started at af1dd3308355626c458828467f1f1388a36bf72b, then added the inside sweep route. The experimental navigation flags remain off.
- Guest playback #136 8bc5a6efb0a70b6073bace0d4216c0263a92dfd0 including #135. Keep both the Brute reset and interrupted-cast cancellation in _on_reset. The trial's existing windup_key tell also carries guard and the relevant branch of the pose (slam angles and rail weight or sweep north space and angle). No new RPC. The joint test runner retains camera and departure checks.
- [Player assignment](https://github.com/GabeSiggy/Wyrdmark/pull/144#issuecomment-8209237702), [guest integration note](https://github.com/GabeSiggy/Wyrdmark/pull/144#issuecomment-8209368377) and [low aim reproduction](https://github.com/GabeSiggy/Wyrdmark/pull/145#issuecomment-8209446238). Player targeting and host-side weapon timing remain with the other agent. No package or save changes.

## Play this branch

Use Godot 4.8 from the repository root with a fresh test profile. No overlay required. Only use a disposable copy if overriding the physics engine. Never add the override to source control.

    godot res://scenes/salt_court_trial.tscn -- --class=barrow_knight --first-person --knight-contact --room=senan --lockkeeper --channel-keeper --autotest=keeper_lab --lab-practice=sweep

Choose slam, sweep or post for repeated attempts with manual movement. Step and inside start on the same respective marks. Close the window to leave. Omit --lab-practice=sweep for the six staged tests. Omit --first-person and --knight-contact for the original third-person comparison. Add --lab-scan for the slam start sweep or --lab-scan-sweep for the rail approach. Both require automated mode. Seed 91027 and 60 Hz physics. The authored slam area is 1.85 m. Contact logging samples tooth proxy shapes on the real player damage signal, not a rendered triangle mesh.

For the Knight response, replace --autotest=keeper_lab and practice flags with --autotest=keeper_counter in first person. This isolates the actual successful drain handler with a staged start, ordinary forward input and held primary attack. The wheel and pack are separate probes. FP8 contact timing is solo practice only. Add --low-aim to reproduce the unaccepted lower aim. No hidden retarget or dummy target.

## Network reproduction

    godot --headless -- --first-person --room=senan --lockkeeper --channel-keeper --class=barrow_knight --autotest=keeper_pose --port=27223 --host --name=Host

Start a second process in a different temporary save folder with --join=127.0.0.1 and --name=Guest in place of --host and --name=Host. Compare the two POSE lines in each log. These are equal-phase samples in local coordinates, not a network latency measurement. The existing keeper_guest test checks both warnings and returns. No real Steam result.

## Status

JOBS=3 LOGS=/tmp/combochecks bash tests/check.sh RUNNING. A separate preliminary suite with six simultaneous jobs had one process killed (salt-start-reef, status 137) and the isolated retry passed. Full combined results and movie review pending.
