# Knight at eye level • review

Updated 2026-12-29 15:10 UTC. Branch chatgpt/knight-first-person based on 1e8e624, stacked on [FP1 #128](https://github.com/GabeSiggy/Wyrdmark/pull/128). [FP2 requirements](../../../specs/first-person-view/knight.md). Retarget to chatgpt/sandbox after FP1 lands, checking the effective diff. No merge authorized.

Launch First Person.cmd, choose 1 and approach the isolated dummy at (-22, 0, -10). Hold left click. X compares with the original presentation and immediate hit behavior. To isolate the timer alone, run the same first-person workshop command without --knight-contact. F6 then 6 tests scale. No new dependencies, network format, imported models or saves.

The sword, gauntlet and bracer are original procedural practice meshes. The grip follows authored poses and a separate wrist-to-elbow orientation. Three timings are shared by the pose and the optional solo damage experiment. Only the default Knight uses this viewmodel. Finger plates are modeled in a fixed grip. Online, third person and ordinary launches use normal combat rules.

Godot 4.8 Forward+ at 60 simulated frames per second recorded contact at 250 ms, 267 ms and 350 ms. Activation uses discrete frame samples. Tests include two chains, a tap, turning away and cancellation. Lowered the first-person near plane after spotting clipping during the raised finish. Optional --blade-film on the knight_contact autotest writes JPEGs at every other frame to an existing ../knight-frames directory. No private captures committed. Check the draft PR for final test results.

Next review motion with the owner. No physical blade sweep yet. Plan a separate world-space resolver, host validation and material responses before changing multiplayer. Check alternate outfits, FOV extremes, nearby walls and genuine controller latency. Leave the encounter agent's trial tuning and campaign geometry untouched.
