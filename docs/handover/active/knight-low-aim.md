# FP9 • REVIEW • 2026-12-30

Player owner. Gabe requested the next player fix after #148. Branch chatgpt/knight-low-aim from 66cba70. [Spec](../../../specs/first-person-view/low-aim.md).

Solo --first-person --knight-contact only. When ordinary targeting misses, check unobstructed lower-body aim at sword distance. Uses the enemy radius and pivot, so it cannot prove blade-to-skin collision. No network timing changes.

Godot 4.8 on Windows. keeper-low failed before and recorded all three contacts at 4.63 m after the fix. Passed bash tests/check.sh keeper-low keeper-counter knight-contact eye-action-knight coop-camera. Next review the camera footage and compare remote attack ticks before any network rollout.
