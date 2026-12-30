# LK19 • ACTIVE • Combat physics and collision lab

Gabe requested an isolated collision lab, coordinated player assignment and first-person comparisons. [Spec](../../../specs/lockkeeper/contact-lab.md). Branch chatgpt/keeper-contact-lab from #143 at 11755af2ea4faf7e7739762511d8bdc082b560ee. Target chatgpt/sandbox at 1c2083bebc03d0c4baf706276055453835cd12a4. Stack after #132, #133, #137, #139, #140 and #143. Preserve #136 for guest playback. Keep main, campaign, saves, release and Forge untouched. No remote dependencies installed. No production code changes.

[Player assignment on #144](https://github.com/GabeSiggy/Wyrdmark/pull/144#issuecomment-8209237702). The player agent owns Knight and spell contact with cover, reticle alignment, guest timing and shared systems. We own the trial. [FP6 overlay](../../../.github/workflows/keeper-contact.yml) uses c9b1c2212ddd2323076c5ac65fef99e50f0bed60 in a disposable checkout. No shared hook requested.

## How to play

Run in Godot 4.8 with isolated saves. In a disposable FP6 overlay, use the workflow copy steps before import. On the unmodified encounter branch omit --first-person for third person.

    godot res://scenes/salt_court_trial.tscn -- --first-person --room=senan --lockkeeper --channel-keeper --class=knight --autotest=keeper_lab --lab-practice=sweep

Choose slam, step, sweep or post. Practice leaves footwork to you and resets after each attempt. Quit the test window to exit. For automated measurement remove --lab-practice=sweep and use --headless --fixed-fps 60 before the scene. Add --lab-scan for the slam window. The actual player moves under game physics. Starts are staged, Senan's autonomous rotation of abilities is paused, and seed 91027 restarts each case. A test-only bronze solid stands in the sweep lane in the final case. Compare with the same position before it appears.

## First finding

The sweep uses tooth intersections. The gallery slam uses an authored impact radius and a world ray. At tick 118 a late step avoids tooth overlap at damage time but still takes 2880 damage at tick 132. This is inside the authored 1.85 m area. It is a presentation concern. Do not change damage or the camera to hide it. The moving collider sample checks existing tooth proxies and not a rendered mesh intersection.

Local overlay 60 and 15 fixed fps passed the five scripted scenarios on both backends. Full JOBS=6 LOGS=/tmp/labchecks bash tests/check.sh  RUNNING. Movement scans on both engines last succeeded at 114, with first failure at 115. Next verify movies, solo practice and exact-head checks.
