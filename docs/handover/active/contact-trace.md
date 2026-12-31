# FP14 • REVIEW • 2026-12-30

Roadmap 4. Player owner, chatgpt/contact-trace on faa8dcc73bd668cff2141e5bf9cd950581d64043 (#157). [Spec](../../../specs/first-person-view/contact-trace.md). Instrumentation only. No damage, reach, backend or network changes.

Godot 4.8 Windows headless. Run bash tests/check.sh trace-sword trace-hammer trace-close trace-close-hammer gesture-library gesture-knight keeper-low. All seven passed. Two earlier exit reports of retained resources stopped reproducing after allowing two seconds for effects to settle. No claim of a general leak fix.

Each run recorded eight local damage events. Tick and sample matched for the initial combo. At the usual yard position ticks 219, 261 and 307 reported sword gaps of 625, 543 and 448 mm. Hammer centreline gaps were 684, 611 and 537 mm. With the player 0.85 m nearer just for that combo, all three crossed the target approximation with both weapons. The rising parapet blocked the hit. Six frames per run showed an obstructed sweep. Sword downhill gap was 704 mm.

Thirteen sample paths undo camera compression and estimate distance to a vertical body segment minus radius. This omits weapon width, the hammer face, boss anatomy and motion between render samples. Do not change melee range from this measurement alone. Next compare an authored third-person edge and eye ray on matching host and guest clocks. Evaluate approach and shoulder extension before changing attack speed. No Steam evidence.
