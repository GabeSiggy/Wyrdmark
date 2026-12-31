# Action combat and held attacks

## Overview
The owner chose action combat for all three classes. Players steer with the mouse and aim. Holding left mouse fills gaps between abilities. This replaces C2, manual locks, and the old default camera. No change to ability slots, loot or class role. The resource redesigns are a separate playtest.

## Requirements
- AX1 Given a human player, when an enemy-directed attack fires, then use the visible enemy under the reticle in range. No Tab, Y, click or previous cast creates a lock. Recheck enemy casts on completion. Ground aiming, facing-based shapes, self effects and friendly support keep their own rules. Automated actors may supply explicit aim.
- AX2 Given gameplay, start mouse steering enabled. V releases the cursor for inspection. With the cursor free, left drag and two-button travel still work but never select enemies. Escape opens settings unless a window or aim preview handles it first.
- AX3 Given a held left button in mouse steering mode, re-aim each beat. Stop on release, loss of focus, UI opening or death. No stored hits or catch-up burst. Require a fresh press after interruption.
- AX4 Given a cast, queued ability, held aim preview or incapacitation, do not interrupt it with a basic attack. Basics never occupy a slot, start a GCD, spend resources or carve. They use the ordinary damage, hit feedback and replicated motion paths.
- AX5 [Guess] A landed hit advances a three-motion sequence with a stronger third hit. A miss, switch of enemy or long gap resets it. Timing, reach, motion, school and low base damage live in data/tuning/basic_attacks.tres. Judge DPS and animation feel in the Yard before locking in values.

## One task
Implement AX1–5 as one input and targeting change. Verify with Yard dummies, controls, settings, bots and the project suite. Test every class before final balance decisions.
