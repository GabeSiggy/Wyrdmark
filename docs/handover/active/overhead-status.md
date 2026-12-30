# Overhead effects • review

chatgpt/overhead-status from sandbox 1c2083b. Enemy, remote player and training ally nameplates show up to two benefits and two afflictions with rounded seconds and a count of further effects. Urgent debuffs take precedence. Hidden names, inactive characters and dead targets suppress the display. Uses the existing replicated aura set. No protocol change.

Verified the health bar checks with a rendered Godot 4.8 window and ran coop-tidebound. The test dummy has a pre-existing stun, so expiry checks look for removal of the specific temporary effects. Use --autotest=health_bars --status-photo from a source checkout to capture a frame one folder above the repo. Check crowded pack overlap and localization. This is a curated list. Unrecognized internal effect IDs stay hidden. No local assets required.
