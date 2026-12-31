# FP13 • REVIEW • 2026-12-30

Gabe requested spell motion after weapons. chatgpt/cast-gestures from cb15f6ea4d9306a8ba22ce1d38fcdae0638c0022. [Spec](../../../specs/first-person-view/cast-gestures.md). Launch --first-person --armory --cast-gestures. Drop the last flag for the control.

Reuse the current ability_used release and cast timing, then apply local grip changes before arm solve. Six motion families cover 93 resources in the paired preview. Keep Lightning Bolt, Drench and paired Powder Run separate. Skip 28 passives. No gameplay or exported dependency changes.

Windows Godot 4.8 passed bash tests/check.sh gesture-library gesture-storm gesture-seer gesture-binder gesture-captain gesture-knight keeper-low. Synthetic library check covers all 124 resources and detects missing offsets and failure to settle. Real Captain Weigh Anchor, staff release and interrupted Lightning Bolt checks passed. This does not verify every animation in live combat. Review transitions, wet and dry visibility, overlapping party casts, distinct class accents, frame cost and dedicated clips next.
